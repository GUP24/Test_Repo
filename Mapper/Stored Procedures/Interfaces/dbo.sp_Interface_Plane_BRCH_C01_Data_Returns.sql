   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Plane_BRCH_C01_Data_Returns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Plane_BRCH_C01_Data_Returns]
GO

CREATE PROCEDURE [dbo].[sp_Interface_Plane_BRCH_C01_Data_Returns]
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will do a change analysis on plane.biz data
			returns for Boca Raton Community Hospital (BRCH).

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				06/1/2007	Created

History:	
			

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 10004
SET		@intJobsID 		= 1049

exec 	dbo.sp_Interface_Plane_BRCH_C01_Data_Returns 	@intEmployersID, 
														@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @varLogMsg				varchar(200)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 10004
	SET 	@intJobsID 			= 1049
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END




/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_dt_BAFFIN_DATAOUTSINGLE		@intEmployersID, 
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		ADDITIONAL CONVERSION
*************************************************************************/

DECLARE @intPersonsCount as int
DECLARE @intPersonsTotal as int
DECLARE @intDepenendentsCount as int
DECLARE @intDepenendentsTotal as int
DECLARE @intPersonsID as int
DECLARE @intDependentsID as int
DECLARE @intMaxSuffixID as int


SET @intPersonsCount = 0
SET @intPersonsTotal = 0

/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneBRCHC01EmpHealth', 'RegionEffectiveDate',			1
*/
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutPlaneBRCHC01FSA', 'EmplContributionAmount', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutPlaneBRCHC01FSA', 'AnnualPledge', '.', '', 0
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPlaneBRCHC01DepDemo', 'DependentSSN'


/*
Update DependentBenefitID = last 2 characters only of the DependentBenefitID
*/

/*
UPDATE	DO
SET DependentBenefitID = SUBSTRING(DependentBenefitID, LEN(RTRIM(DependentBenefitID))-1,2)
FROM	DataOutPlaneBRCHC01DepDemo AS DO
WHERE	DO.[mapJobsID] = @intJobsID

SET @varLogMsg = 'DependentBenefitID DataOutPlaneBRCHC01DepDemo'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END
	
UPDATE	DO
SET DependentBenefitID = SUBSTRING(DependentBenefitID, LEN(RTRIM(DependentBenefitID))-1,2)
FROM	DataOutPlaneBRCHC01DepHealth AS DO
WHERE	DO.[mapJobsID] = @intJobsID

SET @varLogMsg = 'DependentBenefitID DataOutPlaneBRCHC01DepHealth'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END
	
*/

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
/*
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0
*/		
		
		EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
													@intJobsID, 
													@varTableName		= 'DataOutPlaneBRCHC01EmpHealth',
													@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') 	= 	ISNULL(B.[ProductBAFFCode], '''') ',
													@intAddBackTerm		= 0,
													@intAddBackChange	= 0

		EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
													@intJobsID, 
													@varTableName		= 'DataOutPlaneBRCHC01LifeADD',
													@vcAdditionalClause	= '',
													@intAddBackTerm		= 0,
													@intAddBackChange	= 0

		EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
													@intJobsID, 
													@varTableName		= 'DataOutPlaneBRCHC01FSA',
													@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') 	= 	ISNULL(B.[ProductBAFFCode], '''') ',
													@intAddBackTerm		= 0,
													@intAddBackChange	= 0

		EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
													@intJobsID, 
													@varTableName		= 'DataOutPlaneBRCHC01DepHealth',
													@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') 	= 	ISNULL(B.[ProductBAFFCode], '''') AND (A.[DependentsMapperID] = B.[DependentsMapperID]) ',
													@intAddBackTerm		= 1,
													@intAddBackChange	= 0

		EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
													@intJobsID, 
													@varTableName		= 'DataOutPlaneBRCHC01DepDemo',
													@vcAdditionalClause	= ' AND (A.[DependentsMapperID] = B.[DependentsMapperID]) ',
													@intAddBackTerm		= 0,
													@intAddBackChange	= 0

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8
				GOTO ERRORHANDLER
			END

		/**********************************************************************************************	
		--		Update Benefit plan from Archive into Previous Benefit Plan (for changed records)
				DataOutPlaneBRCHC01LifeADD only
		**********************************************************************************************/

		UPDATE DO 
		SET PreviousBenefitPlan = ADO.BenefitPlan
		FROM DataOutPlaneBRCHC01LifeADD DO
			 INNER JOIN ArchiveDataOutPlaneBRCHC01LifeADD ADO ON 	DO.[mapJobsID] = ADO.[mapJobsID]
			 												AND		DO.[EmployeeID] = ADO.[EmployeeID]
		WHERE DO.mapJobsID = @intJobsID
		AND	DO.ActionFlag = 'C'
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END
		/**********************************************************************************************	
		--		Update Employee Coverage table if Dependent Coverage added or dropped
				DataOutPlaneBRCHC01EmpHealth only
		**********************************************************************************************/

		UPDATE DO 
		SET ActionFlag = 'D' --Dropped Dependent
		FROM DataOutPlaneBRCHC01EmpHealth DO
			 INNER JOIN DataOutPlaneBRCHC01DepHealth DDO ON 	DO.[mapJobsID] = DDO.[mapJobsID]
			 												AND		DO.[EmployeeID] = DDO.[EmployeeID]
			 												AND		DO.[ProductBAFFCode] = DDO.[ProductBAFFCode]
			 												AND		DDO.[ActionFlag] IN ('T')
		WHERE DO.mapJobsID = @intJobsID

		UPDATE DO 
		SET ActionFlag = 'A' --Added Dependent
		FROM DataOutPlaneBRCHC01EmpHealth DO
			 INNER JOIN DataOutPlaneBRCHC01DepHealth DDO ON 	DO.[mapJobsID] = DDO.[mapJobsID]
			 												AND		DO.[EmployeeID] = DDO.[EmployeeID]
			 												AND		DO.[ProductBAFFCode] = DDO.[ProductBAFFCode]
			 												AND		DDO.[ActionFlag] IN ('N')
		WHERE DO.mapJobsID = @intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Error out Employee if already waived coverage in prior run
		**********************************************************************************************/

		UPDATE DO 
		SET ErrorFlag = '23' 
		FROM DataOutPlaneBRCHC01EmpHealth DO
			 INNER JOIN ArchiveDataOutPlaneBRCHC01EmpHealth ADO ON 	DO.[mapJobsID] = ADO.[mapJobsID]
			 												AND		DO.[EmployeeID] = ADO.[EmployeeID]
			 												AND		DO.[ProductBAFFCode] = ADO.[ProductBAFFCode]
			 												AND		DO.[OptionBAFFCode]	=	ADO.[OptionBAFFCode]
			 												AND		ADO.[OptionBAFFCode] = '99'
		WHERE 	DO.mapJobsID = @intJobsID
		AND		DO.[OptionBAFFCode] = '99'
		AND		DO.[ActionFlag] IS NOT NULL

		/**********************************************************************************************	
		--		Error out Dependents if the Employee is errored out so that they wont be send to the
		--      file without an employee record.
		**********************************************************************************************/

		UPDATE DO 
		SET ErrorFlag = '22' 
		FROM DataOutPlaneBRCHC01DepHealth DO
			 INNER JOIN DataOutPlaneBRCHC01EmpHealth EDO ON 	DO.[mapJobsID] = EDO.[mapJobsID]
			 												AND		DO.[EmployeeID] = EDO.[EmployeeID]
			 												AND		DO.[ProductBAFFCode] = EDO.[ProductBAFFCode]
			 												AND		EDO.[ErrorFlag] IS NOT NULL
		WHERE DO.mapJobsID = @intJobsID

		UPDATE DO 
		SET ErrorFlag = '22' 
		FROM DataOutPlaneBRCHC01DepDemo DO
			 INNER JOIN DataOutPlaneBRCHC01EmpHealth EDO ON 	DO.[mapJobsID] = EDO.[mapJobsID]
			 												AND		DO.[EmployeeID] = EDO.[EmployeeID]
			 												AND		DO.[ProductBAFFCode] = EDO.[ProductBAFFCode]
			 												AND		EDO.[ErrorFlag] IS NOT NULL
		WHERE DO.mapJobsID = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 13
				GOTO ERRORHANDLER
			END
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	
	
/******************************************************************
		Update File load log ID to current run file load log ID
		so that it will be archived correctly with current loadlogid
*******************************************************************/
	
		UPDATE DataOutPlaneBRCHC01EmpHealth
		SET mapFileLoadLogID = @intLogLoadID
		WHERE mapJobsID = @intJobsID

		UPDATE DataOutPlaneBRCHC01LifeADD
		SET mapFileLoadLogID = @intLogLoadID
		WHERE mapJobsID = @intJobsID

		UPDATE DataOutPlaneBRCHC01FSA
		SET mapFileLoadLogID = @intLogLoadID
		WHERE mapJobsID = @intJobsID

		UPDATE DataOutPlaneBRCHC01DepHealth
		SET mapFileLoadLogID = @intLogLoadID
		WHERE mapJobsID = @intJobsID

		UPDATE DataOutPlaneBRCHC01DepDemo
		SET mapFileLoadLogID = @intLogLoadID
		WHERE mapJobsID = @intJobsID
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11
				GOTO ERRORHANDLER
			END

/******************************************************************
		Archive current load data
		DataIn	-->	ArchiveDataIn	-->	ArchiveDataInHistory
*******************************************************************/
IF @intTestMode = 0
BEGIN
	EXEC	[dbo].[sp_br_ArchiveDataOut_Custom]	@intEmployersID 				=	@intEmployersID, 
											@intJobsID 						=	@intJobsID,
											@varTableName					= 	'DataOutPlaneBRCHC01EmpHealth',
											@varArchiveTableName			=	'ArchiveDataOutPlaneBRCHC01EmpHealth',
											@varArchiveHistoryTableName		=	'ArchiveDataOutPlaneBRCHC01EmpHealthHistory',
											@intTestMode 					=	@intTestMode,
											@intLogHistory					= 	1,
											@intLogErrorsToArchive			= 	1,
											@intPrintSQLOnly 				= 	0


	EXEC	[dbo].[sp_br_ArchiveDataOut_Custom]	@intEmployersID 				=	@intEmployersID, 
											@intJobsID 						=	@intJobsID,
											@varTableName					= 	'DataOutPlaneBRCHC01LifeADD',
											@varArchiveTableName			=	'ArchiveDataOutPlaneBRCHC01LifeADD',
											@varArchiveHistoryTableName		=	'ArchiveDataOutPlaneBRCHC01LifeADDHistory',
											@intTestMode 					=	@intTestMode,
											@intLogHistory					= 	1,
											@intLogErrorsToArchive			= 	1,
											@intPrintSQLOnly 				= 	0

	EXEC	[dbo].[sp_br_ArchiveDataOut_Custom]	@intEmployersID 				=	@intEmployersID, 
											@intJobsID 						=	@intJobsID,
											@varTableName					= 	'DataOutPlaneBRCHC01FSA',
											@varArchiveTableName			=	'ArchiveDataOutPlaneBRCHC01FSA',
											@varArchiveHistoryTableName		=	'ArchiveDataOutPlaneBRCHC01FSAHistory',
											@intTestMode 					=	@intTestMode,
											@intLogHistory					= 	1,
											@intLogErrorsToArchive			= 	1,
											@intPrintSQLOnly 				= 	0

	EXEC	[dbo].[sp_br_ArchiveDataOut_Custom]	@intEmployersID 				=	@intEmployersID, 
											@intJobsID 						=	@intJobsID,
											@varTableName					= 	'DataOutPlaneBRCHC01DepHealth',
											@varArchiveTableName			=	'ArchiveDataOutPlaneBRCHC01DepHealth',
											@varArchiveHistoryTableName		=	'ArchiveDataOutPlaneBRCHC01DepHealthHistory',
											@intTestMode 					=	@intTestMode,
											@intLogHistory					= 	1,
											@intLogErrorsToArchive			= 	1,
											@intPrintSQLOnly 				= 	0

	EXEC	[dbo].[sp_br_ArchiveDataOut_Custom]	@intEmployersID 				=	@intEmployersID, 
											@intJobsID 						=	@intJobsID,
											@varTableName					= 	'DataOutPlaneBRCHC01DepDemo',
											@varArchiveTableName			=	'ArchiveDataOutPlaneBRCHC01DepDemo',
											@varArchiveHistoryTableName		=	'ArchiveDataOutPlaneBRCHC01DepDemoHistory',
											@intTestMode 					=	@intTestMode,
											@intLogHistory					= 	1,
											@intLogErrorsToArchive			= 	1,
											@intPrintSQLOnly 				= 	0

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 12

			GOTO ERRORHANDLER
		END
	

/* Update Registry key with new LoadLogID */

	UPDATE mapJobsRegistry
	SET Value = @intLogLoadID
	WHERE mapJobsID = @intJobsID
	AND KeyValue = 'RestoreArchiveFromLoadLogID'
		
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 14
			GOTO ERRORHANDLER
		END
	
	
END

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

