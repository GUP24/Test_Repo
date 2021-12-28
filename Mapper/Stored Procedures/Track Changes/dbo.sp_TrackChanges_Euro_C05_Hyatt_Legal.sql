CREATE PROCEDURE stage.sp_TrackChanges_Euro_C05_Hyatt_Legal
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C05 Hyatt Legal file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				12/06/2003

History:	Thuy Bui				12/06/2003	Created

			Thuy Bui				01/20/2004	Modified
												@vcAdditionalClause has to include ProductBAFFCode comparision
												since there is one record for each product

Notes:		

Sample:

exec 	sp_TrackChanges_Euro_C05_Hyatt_Legal	45, 423, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 45
	SET @intJobsID 				= 423
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

SET	@varTableName = 'DataOutEuroC05HyattLegal'

EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'TerminationDate',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '30',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 112


/**********************************************************************************************	
		Only send termination record once
**********************************************************************************************/
EXEC [dbo].[sp_br_DoNotSendTerm] 	@intJobsID		= 	@intJobsID,
									@vcTableName	=	'DataOutEuroC05HyattLegal',
									@vcColumnName	=	'TerminationDate',
									@intTimeOrDays	= 	1


/**********************************************************************************************	
		Connie Chang <cchang>, 4/22/2004: 
		Please do not send any termination dates earlier than the plan year. I will update the ISD.
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutEuroC05HyattLegal AS DO
		INNER JOIN camProducts AS PROD
			ON	PROD.[ProductsID] = DO.[CampusProductsID]
			AND	CAST(DO.[TerminationDate] AS datetime) < CAST(PROD.[ProductPlanStartDate] AS datetime)
WHERE	[mapJobsID] = @intJobsID


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
