param([string]$BaseUrl="http://localhost:8088",[Parameter(Mandatory=$true)][string]$AdminKey,[int]$ExpiresInMinutes=30)
$h=@{"X-Atlas-Admin-Key"=$AdminKey};$b=@{expiresInMinutes=$ExpiresInMinutes;description="bootstrap"}|ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/v1/admin/registration-tokens" -Headers $h -ContentType "application/json" -Body $b | Format-List
