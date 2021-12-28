CREATE PROCEDURE stage.sp_JobLogic_Tomasello_DBA_CMC_P01_Payroll_ADP
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from Tomasello CMC to ADP Payroll

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			02/03/2006

History:	Richard W Collins	08/08/2006
			Converted to DP.NET
			
			Gopala				09/19/2006	TD #1650
			Removed deduction code for product 68 as it is no longer reported

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 85
SET		@intJobsID 			= 845
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Tomasello_DBA_CMC_P01_Payroll_ADP]	@intEmployersID, 
																@intJobsID,
																@intLogLoadID,
																@intTestMode,
																@intAuditMode,
																@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 85
	SET		@intJobsID 			= 845
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Tomasello_DBA_CMC_P01_Payroll_ADP'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
		Company Code
**********************************************************************************************/
UPDATE	DO
SET		[CompanyCode]	=	COrg.[EmployerKey]
FROM	DataOutCMCP01PayrollADP AS DO
		INNER JOIN PersonOrgValue50 AS POrg		ON	POrg.[mapJobsID]	=	DO.[mapJobsID]
												AND	POrg.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	POrg.[EmployersID]
												AND	COrg.[OrgFieldID]	=	POrg.[OrgField1ID]
WHERE	DO.[mapJobsID] = @intJobsID


/**********************************************************************************************	
		Zero Pad field
**********************************************************************************************/
UPDATE	DO
SET		[DeductionCode] 	= 	RIGHT('00' + LTRIM(DO.[DeductionCode]), 3)
FROM	DataOutCMCP01PayrollADP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCP01PayrollADP', 'CoverageBeginDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCP01PayrollADP', 'CoverageChangeDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCP01PayrollADP', 'CoverageEndDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCP01PayrollADP', 'CostChangeDate',		101



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '
																	AND	ISNULL(A.[ProductBAFFCode], '''')	=	ISNULL(B.[ProductBAFFCode], '''')
																	',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '8',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '10',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '12',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '26',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '30',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '40',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '66',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '68',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/**********************************************************************************************	
		If the deduction amount is zero, indicated with a ~ prior to the deduction code in Field 5 and leave this field blank
**********************************************************************************************/
UPDATE	DO
SET		[DeductionCode] 	= 	
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount]	=	NULL,
		[ActionFlag] 		=	
			CASE
				WHEN DO.[ActionFlag] IS NULL THEN 'T'
				ELSE 'T'
			END
FROM	DataOutCMCP01PayrollADP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		CAST(ISNULL([DeductionAmount], '0') AS float) = CAST('0' AS float)


/**********************************************************************************************	
		Termination
		A tilda (~) prior to the code indicates that this deduction has been cancelled 
		(coverage end date has valid value) for this employee or if employee has opted out of coverage.
**********************************************************************************************/
UPDATE	DO
SET		[DeductionCode] 	= 	
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount]	=	NULL,
		[ActionFlag] 		=	
			CASE
				WHEN DO.[ActionFlag] IS NULL THEN 'T'
				ELSE 'T'
			END
FROM	DataOutCMCP01PayrollADP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[CoverageEndDate] IS NOT NULL


/**********************************************************************************************	
		If  a tilde ~ is present for a deduction code and coverageenddate is NULL then set this 
			date to most current coveragebegindate for same product minus one day
		Else leave blank
		
		This s/b done as a part of adding back termination record already!
**********************************************************************************************/


/*************************************************************************
001 = Product 1 
002 = Product 2 
008 = Product 8 
010 = Product 10 
012 = Product 12
014 = Product 14 
016 = Product 16 
018 = Product 18 
026 = Product 26 
030 = Product 30 
040 = Product 40 
066 = Product 66 
068 = Product 68 (removed 9/19/2006)

Else, do not report
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutCMCP01PayrollADP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
-- TD #1650 Removed Product 68
AND		[ProductBAFFCode] NOT IN ('1', '2', '8', '10', '12', '14', '16', '18', '26', '30', '40', '66')


/**********************************************************************************************	
		Do not send term more than once
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutCMCP01PayrollADP AS DO
		INNER JOIN ArchiveDataOutCMCP01PayrollADP AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
															AND	ADO.[MapperID]			=	DO.[MapperID]
															AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
															AND	ISNULL(ADO.[ActionFlag], '') = 'T'
															AND	(
																	ADO.[DeductionCode]		=	DO.[DeductionCode]
																	OR
																	ISNULL(ADO.[CoverageEndDate], '')	=	ISNULL(DO.[CoverageEndDate], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'T'

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
