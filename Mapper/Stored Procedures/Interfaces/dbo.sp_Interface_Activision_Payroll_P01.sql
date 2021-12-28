CREATE PROCEDURE stage.sp_Interface_Activision_Payroll_P01
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				06/10/2004

History:	Thuy Bui				06/10/2004	Created

			Richard W Collins		08/16/2005	Updated per ISD 2005.04
												New DEDUCTION field logic used when determining amount for 4 new products 
												that were added to the BENEFIT field
			
			Thuy Bui				10/06/2005	Activision-P01-Payroll: ISD changes from 2005.03 not made
			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 957
SET		@intJobsID 		= 514

exec 	[dbo].[sp_Interface_Activision_Payroll_P01] @intEmployersID, 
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 957
	SET 	@intJobsID 			= 514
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
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
	Add a record for Products 8,14,16,18
*************************************************************************/
INSERT 	INTO DataOutActivisionPayrollP01
	 	(
	 	[mapEmployersID], 
		[mapJobsID], 
		[mapFileLoadLogID], 
		[PersonsID], 
		[SubscriberMapperID], 
		[IsSubscriber], 
		[PersonsMapperID], 
		[MapperID], 
		[ORGFIELD1ID], 
		[RECORD_ID], 
		[SSN], 
		[FIRST_NAME], 
		[LAST_NAME], 
		[BENEFIT], 
		[COVERAGE_LEVEL],   -- 
		[EFFECTIVE_DATE], 
		[DEPARTMENT], 
		[LOCATION_COMP_ID], 
		[DATE_OF_TERM], 
		[DEDUCTION], 
		[OptionBAFFCode], 
		[ProductBAFFCode], 
		[CoverageLevelBAFFCode], 
		[CampusProductsID], 
		[CampusOptionsID], 
		[CampuseeCoverageLevelsID], 
		[IncludeInFile], 
		[ArchiveData]
		)
		(
		SELECT 	DISTINCT 
				@intEmployersID, 
				@intJobsID, 
				@intLogLoadID, 
				[P].[PersonsID], 
				[P].[MapperID], 
				1, 
				[P].[MapperID], 
				[P].[MapperID], 
				[COrg].[EmployerKey], 
				'E', 
				[P].[SSN], 
				[P].[FirstName], 
				[P].[LastName], 
				'SUPP',   -- Benefit
				'0', 		-- CoverageLevel
				NULL, 		-- Effective Date
				[P].[Department], 
				[COrg].[OrgFieldValue], 
				NULL, 	-- Date of Term
				NULL, 	-- Deduction
				NULL, 
				'999', 	-- Combined BAFF Code for products 8,14,16,18 for Track changes purposes.
				NULL, 
				NULL, 
				NULL, 
				NULL, 
				1, 
				1
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				LEFT JOIN PersonOrgValue50 AS Org		ON 	Org.[mapJobsID] 			= 	P.[mapJobsID]
														AND	Org.[EmployersID] 			= 	P.[EmployersID]
														AND	Org.[PersonsID] 			= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31 AS COrg	ON 	COrg.[EmployersID] 			= 	Org.[EmployersID]
														AND	Corg.[OrgFieldID] 			= 	Org.[OrgField1ID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	EL.[LocationFlag] = 0
		AND 	PROD.[EmployerKey] IN ('8', '14', '16', '18')
		AND 	OPT.[OptOutFlag] = 0
		)


/***********************************************************
	Update Deduction amount for the 999 record (products 8,14,16,18)
	as the summation of all of the PayPeriodCostPre?
***********************************************************/

Create Table #Deductions
(
	PersonsID	int,
	Deduction	float
)

Insert INTO #Deductions
SELECT	DO.PersonsID, SUM(PC.[PayPeriodCostPost])
FROM	DataOutActivisionPayrollP01 DO
		INNER JOIN	PersonCoverage50 as PC
			ON	DO.[mapJobsID]	=	PC.[mapJobsID]
			AND	DO.[PersonsID]	=	PC.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]	
WHERE	DO.[mapJobsID] = @intJobsID
AND 	PROD.[EmployerKey] IN ('8', '14', '16', '18')
AND 	OPT.[OptOutFlag] = 0
AND		PC.[CoverageEndDate] IS NULL
AND		DO.[ProductBAFFCode] = '999'
Group By 
		DO.PersonsID



UPDATE	DO
SET		DO.[DEDUCTION] = D.[Deduction]
FROM	DataOutActivisionPayrollP01 DO
		INNER JOIN	#Deductions as D
			ON	DO.[PersonsID]	=	D.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '999'

Drop Table #Deductions


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

	
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutActivisionPayrollP01', 'SSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionPayrollP01', 'EFFECTIVE_DATE',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionPayrollP01', 'DATE_OF_TERM',		101

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
												AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''')
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '3',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '90',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1

		
		/***********************************************************
			TODO:
			
			Products 8,14,16,18 Term record Add-back logic
		***********************************************************/
		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
						Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutActivisionPayrollP01',
									@vcColumnName	= 'DATE_OF_TERM',
									@intTimeOrDays	= 1


		/*************************************************************************
						DEDUCTION
		*************************************************************************/
		UPDATE	DO
		SET		[DEDUCTION] = '0.00'
		FROM	DataOutActivisionPayrollP01 AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[DATE_OF_TERM] IS NOT NULL


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END
	END
	

/**********************************************************************************************	
				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
EXEC dbo.sp_br_ZeroPad	@intEmployersID, 
						@intJobsID


EXEC dbo.sp_br_Surround_Fields_With_Double_Quotes	@intJobsID


/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
