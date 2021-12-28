CREATE PROCEDURE stage.sp_get_SSISPackageConfig
(
	@intJobID int,
	@intProcessOrder int
)

AS

/******************************************************************
Purpose :	This proc will get information about SSIS packages 
			configured in mapJobSSISPackageConfig table for the 
			@intJobID and @intProcessOrder passed in
Inputs  :   mapJobsID
Returns :   PackageName
			PackageConfigFile
			DefaultConfigFile
Authors	:	Jeremy Gannaway		08/07/2012
History	:	
			Jeremy Gannaway		02/27/2013
			-Modified to have the process order passed in rather than
			retrieving it from a table
Notes	:		
*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

SELECT 
	 JPC.ssisPackageName as PackageName
	,JPC.ssisPackageConfigFile as PackageConfigFile
	,DPC.ssisPackageConfigFile as DefaultConfigFile
	,IsNull(JR.Value,'0') as UseSSIS64Bit
	
FROM mapJobSSISPackageConfig JPC	

	LEFT JOIN mapJobSSISPackageconfig DPC
		ON JPC.ssisPackageName = DPC.ssisPackageName
		AND DPC.mapJobID = -1	
		
	LEFT JOIN mapJobsRegistry JR
		ON JPC.mapJobID = JR.mapJobsID
		And JR.KeyValue = 'Use_SSIS_64Bit'	
		
WHERE JPC.mapJobID = @intJobID	
	AND JPC.ProcessOrder = @intProcessOrder

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
