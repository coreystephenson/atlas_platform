using Npgsql;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

var b=WebApplication.CreateBuilder(args);
var cs=b.Configuration.GetConnectionString("Atlas") ?? throw new Exception("ConnectionStrings:Atlas missing");
var adminKey=b.Configuration["Atlas:AdminKey"] ?? throw new Exception("Atlas:AdminKey missing");
b.Services.AddHealthChecks();
var app=b.Build();

static string Hash(string value)=>Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(value))).ToLowerInvariant();
static string Token()=>Convert.ToHexString(RandomNumberGenerator.GetBytes(32)).ToLowerInvariant();

async Task<NpgsqlConnection> Open(CancellationToken ct){var c=new NpgsqlConnection(cs);await c.OpenAsync(ct);return c;}

await using(var c=await Open(default)){
 await using var init=new NpgsqlCommand("CREATE TABLE IF NOT EXISTS schema_migrations(id text primary key, applied_at timestamptz not null default now())",c);await init.ExecuteNonQueryAsync();
 var dir=Path.Combine(AppContext.BaseDirectory,"migrations");
 foreach(var file in Directory.GetFiles(dir,"*.sql").OrderBy(x=>x)){
  var id=Path.GetFileName(file);await using var q=new NpgsqlCommand("SELECT EXISTS(SELECT 1 FROM schema_migrations WHERE id=$1)",c);q.Parameters.AddWithValue(id);
  if((bool)(await q.ExecuteScalarAsync()??false))continue;
  await using var tx=await c.BeginTransactionAsync();await using var m=new NpgsqlCommand(await File.ReadAllTextAsync(file),c,tx);await m.ExecuteNonQueryAsync();
  await using var r=new NpgsqlCommand("INSERT INTO schema_migrations(id) VALUES($1)",c,tx);r.Parameters.AddWithValue(id);await r.ExecuteNonQueryAsync();await tx.CommitAsync();
 }
}

app.MapHealthChecks("/health/live");app.MapHealthChecks("/health/ready");
app.MapGet("/",()=>Results.Redirect("/index.html"));
app.UseDefaultFiles();app.UseStaticFiles();

app.MapPost("/api/v1/admin/registration-tokens",async(HttpContext ctx,CreateToken req,CancellationToken ct)=>{
 var supplied=ctx.Request.Headers["X-Atlas-Admin-Key"].ToString();if(supplied!=adminKey)return Results.Unauthorized();
 var token=Token();var expires=DateTimeOffset.UtcNow.AddMinutes(Math.Clamp(req.ExpiresInMinutes,1,1440));await using var c=await Open(ct);
 await using var q=new NpgsqlCommand("INSERT INTO registration_tokens(token_hash,description,expires_at) VALUES($1,$2,$3) RETURNING id",c);q.Parameters.AddWithValue(Hash(token));q.Parameters.AddWithValue((object?)req.Description??DBNull.Value);q.Parameters.AddWithValue(expires);
 var id=(Guid)(await q.ExecuteScalarAsync(ct))!;return Results.Created($"/api/v1/admin/registration-tokens/{id}",new{id,token,expiresAt=expires});
});

app.MapPost("/api/v1/agents/register",async(HttpContext ctx,RegisterAgent req,CancellationToken ct)=>{
 var bearer=ctx.Request.Headers.Authorization.ToString();if(!bearer.StartsWith("Bearer "))return Results.Unauthorized();var reg=bearer[7..].Trim();
 await using var c=await Open(ct);await using var tx=await c.BeginTransactionAsync(ct);
 await using var consume=new NpgsqlCommand("UPDATE registration_tokens SET consumed_at=now() WHERE token_hash=$1 AND consumed_at IS NULL AND expires_at>now() RETURNING id",c,tx);consume.Parameters.AddWithValue(Hash(reg));
 if(await consume.ExecuteScalarAsync(ct) is null){await tx.RollbackAsync(ct);return Results.Unauthorized();}
 await using var seq=new NpgsqlCommand("SELECT nextval('resource_code_sequence')",c,tx);var n=Convert.ToInt64(await seq.ExecuteScalarAsync(ct));var code=$"ATL-SRV-{n:000000}";var node=Guid.NewGuid();var agent=Token();
 await using(var q=new NpgsqlCommand("INSERT INTO resources(id,resource_code,resource_type,name) VALUES($1,$2,'server',$3)",c,tx)){q.Parameters.AddWithValue(node);q.Parameters.AddWithValue(code);q.Parameters.AddWithValue(req.Hostname);await q.ExecuteNonQueryAsync(ct);}
 await using(var q=new NpgsqlCommand(@"INSERT INTO managed_nodes(resource_id,hostname,primary_ip,profile,os_name,os_version,kernel_version,architecture,virtualization_type,docker_version,compose_version,agent_version,status,last_seen_at) VALUES($1,$2,NULLIF($3,'')::inet,$4,$5,$6,$7,$8,$9,$10,$11,$12,'online',now())",c,tx)){
  q.Parameters.AddWithValue(node);q.Parameters.AddWithValue(req.Hostname);q.Parameters.AddWithValue(req.PrimaryIp??"");q.Parameters.AddWithValue(req.Profile??"unknown");q.Parameters.AddWithValue(req.OsName);q.Parameters.AddWithValue(req.OsVersion);q.Parameters.AddWithValue((object?)req.KernelVersion??DBNull.Value);q.Parameters.AddWithValue(req.Architecture);q.Parameters.AddWithValue((object?)req.VirtualizationType??DBNull.Value);q.Parameters.AddWithValue((object?)req.DockerVersion??DBNull.Value);q.Parameters.AddWithValue((object?)req.ComposeVersion??DBNull.Value);q.Parameters.AddWithValue(req.AgentVersion);await q.ExecuteNonQueryAsync(ct);}
 await using(var q=new NpgsqlCommand("INSERT INTO agent_credentials(node_id,token_hash) VALUES($1,$2)",c,tx)){q.Parameters.AddWithValue(node);q.Parameters.AddWithValue(Hash(agent));await q.ExecuteNonQueryAsync(ct);}await tx.CommitAsync(ct);
 return Results.Created($"/api/v1/nodes/{node}",new{nodeId=node,resourceCode=code,agentToken=agent,heartbeatIntervalSeconds=60});
});

app.MapPost("/api/v1/agents/{node:guid}/heartbeat",async(Guid node,HttpContext ctx,Heartbeat h,CancellationToken ct)=>{
 var bearer=ctx.Request.Headers.Authorization.ToString();if(!bearer.StartsWith("Bearer "))return Results.Unauthorized();await using var c=await Open(ct);
 await using(var auth=new NpgsqlCommand("SELECT EXISTS(SELECT 1 FROM agent_credentials WHERE node_id=$1 AND token_hash=$2 AND revoked_at IS NULL)",c)){auth.Parameters.AddWithValue(node);auth.Parameters.AddWithValue(Hash(bearer[7..].Trim()));if(!(bool)(await auth.ExecuteScalarAsync(ct)??false))return Results.Unauthorized();}
 await using var tx=await c.BeginTransactionAsync(ct);await using(var q=new NpgsqlCommand("INSERT INTO heartbeats(node_id,recorded_at,cpu_percent,memory_used_bytes,memory_total_bytes,disk_used_bytes,disk_total_bytes,uptime_seconds) VALUES($1,$2,$3,$4,$5,$6,$7,$8)",c,tx)){q.Parameters.AddWithValue(node);q.Parameters.AddWithValue(h.RecordedAt);q.Parameters.AddWithValue(h.CpuPercent);q.Parameters.AddWithValue(h.MemoryUsedBytes);q.Parameters.AddWithValue(h.MemoryTotalBytes);q.Parameters.AddWithValue(h.DiskUsedBytes);q.Parameters.AddWithValue(h.DiskTotalBytes);q.Parameters.AddWithValue(h.UptimeSeconds);await q.ExecuteNonQueryAsync(ct);}await using(var q=new NpgsqlCommand("UPDATE managed_nodes SET last_seen_at=now(),status='online' WHERE resource_id=$1",c,tx)){q.Parameters.AddWithValue(node);await q.ExecuteNonQueryAsync(ct);}await tx.CommitAsync(ct);return Results.Accepted();
});

app.MapGet("/api/v1/nodes",async(CancellationToken ct)=>{var list=new List<object>();await using var c=await Open(ct);await using var q=new NpgsqlCommand(@"SELECT r.id,r.resource_code,n.hostname,CASE WHEN n.last_seen_at<now()-interval '180 seconds' THEN 'offline' ELSE n.status END,host(n.primary_ip),n.os_name,n.os_version,n.docker_version,n.compose_version,n.agent_version,n.last_seen_at,h.cpu_percent,h.memory_used_bytes,h.memory_total_bytes,h.disk_used_bytes,h.disk_total_bytes,h.uptime_seconds FROM managed_nodes n JOIN resources r ON r.id=n.resource_id LEFT JOIN LATERAL(SELECT * FROM heartbeats h WHERE h.node_id=n.resource_id ORDER BY recorded_at DESC LIMIT 1)h ON true ORDER BY n.hostname",c);await using var rd=await q.ExecuteReaderAsync(ct);while(await rd.ReadAsync(ct))list.Add(new{id=rd.GetGuid(0),resourceCode=rd.GetString(1),hostname=rd.GetString(2),status=rd.GetString(3),primaryIp=rd.IsDBNull(4)?null:rd.GetString(4),osName=rd.IsDBNull(5)?null:rd.GetString(5),osVersion=rd.IsDBNull(6)?null:rd.GetString(6),dockerVersion=rd.IsDBNull(7)?null:rd.GetString(7),composeVersion=rd.IsDBNull(8)?null:rd.GetString(8),agentVersion=rd.GetString(9),lastSeenAt=rd.IsDBNull(10)?null:rd.GetFieldValue<DateTimeOffset?>(10),cpuPercent=rd.IsDBNull(11)?null:rd.GetDecimal(11),memoryUsedBytes=rd.IsDBNull(12)?null:rd.GetInt64(12),memoryTotalBytes=rd.IsDBNull(13)?null:rd.GetInt64(13),diskUsedBytes=rd.IsDBNull(14)?null:rd.GetInt64(14),diskTotalBytes=rd.IsDBNull(15)?null:rd.GetInt64(15),uptimeSeconds=rd.IsDBNull(16)?null:rd.GetInt64(16)});return Results.Ok(list);});
app.Run();
record CreateToken(int ExpiresInMinutes=30,string? Description=null);
record RegisterAgent(string Hostname,string OsName,string OsVersion,string Architecture,string AgentVersion,string? PrimaryIp,string? VirtualizationType,string? Profile,string? KernelVersion,string? DockerVersion,string? ComposeVersion);
record Heartbeat(DateTimeOffset RecordedAt,long UptimeSeconds,decimal CpuPercent,long MemoryUsedBytes,long MemoryTotalBytes,long DiskUsedBytes,long DiskTotalBytes);
