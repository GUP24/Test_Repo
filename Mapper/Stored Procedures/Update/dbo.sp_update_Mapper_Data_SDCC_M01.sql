CREATE PROCEDURE stage.sp_Update_Mapper_Data_SDCC_M01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Census load logic per the ISD for SDCC M01

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Gopala			06/1/2006

History:	

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_SDCC_M01 92, 907
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 92
	SET @intJobsID 				= 907
*/

/******************************************************************
		We will load only Product 14 (EE Supplemental Life) EC record.
		All other EC records will not be loaded.
*******************************************************************/

UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	AppPersonCoverage50 AS PM
		INNER JOIN camProducts AS CP ON CP.[EmployersID] 	= 	PM.[EmployersID]
										AND CP.[ProductsID] = PM.[ProductsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		CP.[EmployerKey] <> '14'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating ChangeFlag with AppPersonCoverage50'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
