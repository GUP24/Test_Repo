CREATE PROCEDURE [STAGE].[sp_Sync_Select_mapiMaxOutboundConfig]
(
	@intEmployersID int,
	@intJobsID int
)

AS

/******************************************************************
Purpose :	This Proc will select data from the mapiMaxOutboundConfig 
			source table when MCC syncs data between environments.			
Inputs  :   intEmployersID
			intJobsID			
Returns :   None
Created :	10/06/2012
History	:	

*******************************************************************/

DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT
	 mapJobID
	,GroupID
	,GroupDescription
	,GroupConversionValue
	,ProductID
	,ProductDescription
	,ProductConversionValue
	,ChangesOnly
	,Active
	,DataChangeDate
	,AuditLogonID
FROM mapiMaxOutboundConfig
WHERE mapJobID = @intJobsID

END TRY
BEGIN CATCH

	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

GO

EXEC DBA.StageToDBO

GO