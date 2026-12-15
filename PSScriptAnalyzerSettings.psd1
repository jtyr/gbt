@{
    ExcludeRules = @(
        # The cars set the variables which are used by the models
        # (sources/gbts/car/_models.ps1) via the dynamic scoping
        'PSUseDeclaredVarsMoreThanAssignments'
        # The internal functions are called with positional parameters
        'PSAvoidUsingPositionalParameters'
        # The settings from the config file are loaded from 'gbt -export pwsh'
        'PSAvoidUsingInvokeExpression'
        # The list of ignored SSH hosts can be defined as a global array
        'PSAvoidGlobalVars'
        # The test helpers change only the test environment
        'PSUseShouldProcessForStateChangingFunctions'
    )
}
