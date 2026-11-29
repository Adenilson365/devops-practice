try {
    $service = Get-Service `
      -Name "teste" `
      -ErrorAction Stop

      Write-Output "Service Status: $($service.Status)"

}
catch {
    <#Do this if a terminating exception happens#>
    Write-Error "Failed to query Service: $($_.Exception.Message)"
    exit 1
}