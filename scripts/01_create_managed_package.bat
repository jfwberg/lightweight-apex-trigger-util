REM Package Create Config
SET devHub=devHubAlias
SET packageName=Lightweight - Apex Trigger Util
SET packageDescription=A lightweight set of commonly used Apex Trigger Utilities
SET packageType=Managed
SET packagePath=force-app/package

REM Package Config
SET packageId=0HoP300000001grKAA
SET packageVersionId=04tP3000001bUo9IAE

REM Create package
sf package create --name "%packageName%" --description "%packageDescription%" --package-type "%packageType%" --path "%packagePath%" --target-dev-hub "%devHub%"

REM Create package version
sf package version create --package "%packageName%"  --target-dev-hub "%devHub%" --code-coverage --installation-key-bypass --wait 30

REM Delete package
sf package:delete -p %packageId% --target-dev-hub "%devHub%" --no-prompt

REM Delete package version
sf package:version:delete -p "%packageVersionId%" --target-dev-hub "%devHub%" --no-prompt

REM Promote package
sf package:version:promote -p "%packageVersionId%" --target-dev-hub "%devHub%" --no-prompt

REM Install package
sf package install -p "%packageVersionId%" -w 30