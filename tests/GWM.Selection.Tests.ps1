$modulePath = Join-Path $PSScriptRoot '..\src\GWM.Core.psm1'
Import-Module -Name $modulePath -Force

Describe 'GWM repository selection' {
    BeforeEach {
        $script:Repositories = @(
            [pscustomobject]@{ Name = 'Tymetry'; Path = 'C:\workspace\Tymetry'; Remote = 'origin' },
            [pscustomobject]@{ Name = 'Platforma'; Path = 'C:\workspace\Platforma'; Remote = 'origin' }
        )
    }

    It 'returns all discovered repositories when no selection is supplied' {
        $selected = @(Resolve-GwmRepositorySelection -Repositories $script:Repositories)
        $selected.Count | Should Be 2
    }

    It 'selects a single repository using case-insensitive exact matching' {
        $selected = @(Resolve-GwmRepositorySelection -Repositories $script:Repositories -Names @('tymETRy'))
        $selected.Count | Should Be 1
        $selected[0].Name | Should Be 'Tymetry'
    }

    It 'preserves the requested order for multiple repositories' {
        $selected = @(Resolve-GwmRepositorySelection -Repositories $script:Repositories -Names @('Platforma', 'Tymetry'))
        (@($selected | ForEach-Object { $_.Name }) -join ',') | Should Be 'Platforma,Tymetry'
    }

    It 'rejects an unknown repository name' {
        { Resolve-GwmRepositorySelection -Repositories $script:Repositories -Names @('Unknown') } | Should Throw
    }

    It 'rejects duplicate selections case-insensitively' {
        { Resolve-GwmRepositorySelection -Repositories $script:Repositories -Names @('Tymetry', 'tymETRy') } | Should Throw
    }

    It 'rejects ambiguous discovered names' {
        $duplicates = @($script:Repositories) + @([pscustomobject]@{ Name = 'Tymetry'; Path = 'C:\other\Tymetry'; Remote = 'origin' })
        { Resolve-GwmRepositorySelection -Repositories $duplicates -Names @('Tymetry') } | Should Throw
    }

    It 'rejects empty repository names' {
        { Resolve-GwmRepositorySelection -Repositories $script:Repositories -Names @(' ') } | Should Throw
    }
}
