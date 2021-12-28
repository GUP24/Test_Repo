CREATE PROCEDURE stage.sp_Interface_PERA_C04_Unum_ESO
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

Authors	:	Thuy Bui				04/18/2005

History:	Thuy Bui				04/18/2005	Created from a copy of MKI C02

			Thuy Bui				05/04/2005	Connie Chang <cchang>, 5/2/2005: 
												I updated the ISD - do not inlcude members with termation date equal to 
												or less than 4/1/2005. 
												What is the issue with #3? 
												3. The life does not seem to be excluding people who did not have active 
												elections for plan 1 through 7.
												Do not send people w/ EE_Voluntary_Life_Current_Volume & 
												EE_Voluntary_ADD_Current_Volume = 0
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 68
SET		@intJobsID 		= 679

exec 	dbo.sp_Interface_PERA_C04_Unum_ESO 	@intEmployersID, 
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
	SET 	@intEmployersID 	= 68
	SET 	@intJobsID 			= 679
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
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
		Additional Mapping
*************************************************************************/
DECLARE	@dtPlanStartDate	datetime
DECLARE	@dtPlanEndDate		datetime


SET	@dtPlanStartDate = CAST('04/01/' + CAST(YEAR(GETDATE()) AS varchar) AS datetime)
SET	@dtPlanEndDate = CAST(MONTH(DATEADD(dd, -1, @dtPlanStartDate)) AS varchar) +
						'/' +
						CAST(DAY(DATEADD(dd, -1, @dtPlanStartDate)) AS varchar) +
						'/' +
						CAST(YEAR(DATEADD(yy, 1, @dtPlanStartDate)) AS varchar)


/*************************************************************************
		Age
*************************************************************************/
UPDATE	DO
SET		[Age] = [dbo].[CalcAge]([EE_Birth_Date], @dtPlanStartDate)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 1 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode14] = OPT.[EmployerKey]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 2 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode92] = OPT.[EmployerKey]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'92'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 3 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode93] = OPT.[EmployerKey]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'93'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 4 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode94] = OPT.[EmployerKey]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'94'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 5 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode95] = OPT.[EmployerKey]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'95'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 6 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode96] = OPT.[EmployerKey],
		[ProductBAFFCode96LifeVol] = PC.[Volume],
		[ProductBAFFCode96ADDVol] = PC.[Volume]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'96'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 7 Information
*************************************************************************/
UPDATE	DO
SET		[OptionBAFFCode97] = OPT.[EmployerKey],
		[ProductBAFFCode97LifeVol] = PC.[Volume],
		[ProductBAFFCode97ADDVol] = PC.[Volume]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'97'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Plan 1 Volume Information
*************************************************************************/
UPDATE	DO
SET		[ProductBAFFCode14LifeVol] 	= 	V.[LifeVolume],
		[ProductBAFFCode14ADDVol] 	= 	V.[ADDVolume]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PERAC04Volume AS V 	ON	V.[ProductBAFFCode]	=	'14'
										AND	V.[OptionBAFFCode]	=	DO.[OptionBAFFCode14]
										AND	DO.[Age]			>=	V.[MinAge]
										AND	DO.[Age]			<=	V.[MaxAge]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[OptionBAFFCode14]	IS NOT NULL


/*************************************************************************
		Plan 3 Volume Information
*************************************************************************/
UPDATE	DO
SET		[ProductBAFFCode93LifeVol] 	= 	V.[LifeVolume],
		[ProductBAFFCode93ADDVol] 	= 	V.[ADDVolume]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PERAC04Volume AS V 	ON	V.[ProductBAFFCode]	=	'93'
										AND	V.[OptionBAFFCode]	=	DO.[OptionBAFFCode93]
										AND	DO.[Age]			>=	V.[MinAge]
										AND	DO.[Age]			<=	V.[MaxAge]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[OptionBAFFCode93]	IS NOT NULL


/*************************************************************************
		Plan 4 Volume Information
*************************************************************************/
UPDATE	DO
SET		[ProductBAFFCode94LifeVol] 	= 	V.[LifeVolume],
		[ProductBAFFCode94ADDVol] 	= 	V.[ADDVolume]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PERAC04Volume AS V 	ON	V.[ProductBAFFCode]	=	'94'
										AND	V.[OptionBAFFCode]	=	DO.[OptionBAFFCode94]
										AND	DO.[Age]			>=	V.[MinAge]
										AND	DO.[Age]			<=	V.[MaxAge]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[OptionBAFFCode94]	IS NOT NULL


/*************************************************************************
		Plan 5 Volume Information
*************************************************************************/
UPDATE	DO
SET		[ProductBAFFCode95LifeVol] 	= 	V.[LifeVolume],
		[ProductBAFFCode95ADDVol] 	= 	V.[ADDVolume]
FROM	DataOutPERAC04UnumESO AS DO
		INNER JOIN PERAC04Volume AS V 	ON	V.[ProductBAFFCode]	=	'95'
										AND	V.[OptionBAFFCode]	=	DO.[OptionBAFFCode95]
										AND	DO.[Age]			>=	V.[MinAge]
										AND	DO.[Age]			<=	V.[MaxAge]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[OptionBAFFCode95]	IS NOT NULL


/*************************************************************************
		EE_Voluntary_Life_Current_Volume Information
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_Life_Current_Volume] 	= 	CAST(
														(
														ISNULL(ProductBAFFCode14LifeVol, 0) +
														ISNULL(ProductBAFFCode92LifeVol, 0) +
														ISNULL(ProductBAFFCode93LifeVol, 0) +
														ISNULL(ProductBAFFCode94LifeVol, 0) +
														ISNULL(ProductBAFFCode95LifeVol, 0) +
														ISNULL(ProductBAFFCode96LifeVol, 0) +
														ISNULL(ProductBAFFCode97LifeVol, 0) 
														) AS varchar
													)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EE_Voluntary_Life_Effective_Date Information
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_Life_Effective_Date] 	= 	
			(
				SELECT	MIN(PC.[CoverageBeginDate])
				FROM	PersonCoverage50 AS PC	
				INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey]	IN	('14', '91', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
													AND	OPT.[ProductsID]	=	PC.[ProductsID]
													AND	OPT.[OptionsID]		=	PC.[OptionsID]
													AND	OPT.[OptOutFlag]	=	0
				WHERE	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EE_Voluntary_Life_Loss_of_Coverage_Date Information
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	
			(
				SELECT	MAX(PC.[CoverageEndDate])
				FROM	PersonCoverage50 AS PC	
				INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey]	IN	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
													AND	OPT.[ProductsID]	=	PC.[ProductsID]
													AND	OPT.[OptionsID]		=	PC.[OptionsID]
													AND	OPT.[OptOutFlag]	=	0
				WHERE	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EE_Voluntary_ADD_Current_Volume Information
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_ADD_Current_Volume] 	= 	CAST(
														(
														ISNULL(ProductBAFFCode14ADDVol, 0) +
														ISNULL(ProductBAFFCode92ADDVol, 0) +
														ISNULL(ProductBAFFCode93ADDVol, 0) +
														ISNULL(ProductBAFFCode94ADDVol, 0) +
														ISNULL(ProductBAFFCode95ADDVol, 0) 
														) AS varchar
													)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EE_Voluntary_ADD_Effective_Date Information
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_ADD_Effective_Date] 	= 	
			(
				SELECT	MIN(PC.[CoverageBeginDate])
				FROM	PersonCoverage50 AS PC	
				INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey]	IN	('14', '92', '93', '94', '95')
				INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
													AND	OPT.[ProductsID]	=	PC.[ProductsID]
													AND	OPT.[OptionsID]		=	PC.[OptionsID]
													AND	OPT.[OptOutFlag]	=	0
				WHERE	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EE_Voluntary_ADD_Loss_of_Coverage_Date Information
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	
			(
				SELECT	MAX(PC.[CoverageEndDate])
				FROM	PersonCoverage50 AS PC	
				INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
													AND	PROD.[ProductsID]	=	PC.[ProductsID]
													AND	PROD.[EmployerKey]	IN	('14', '91', '92', '93', '94', '95')
				INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
													AND	OPT.[ProductsID]	=	PC.[ProductsID]
													AND	OPT.[OptionsID]		=	PC.[OptionsID]
													AND	OPT.[OptOutFlag]	=	0
				WHERE	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			)
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EE_Country
		If EE State equals FC, then populate with the value in the field or space fill.
		
		If EE State equals AB, BC, MB, NB, NL, NT, NS, NU, ON, PE, QC, SK or YT, then populate with `CANADA'.
		
		If not, then populate with `USA'.
*************************************************************************/
UPDATE	DO
SET		[EE_Country] 	= 	
			CASE
				WHEN [EE_State] = 'FC' THEN [EE_Country]
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				ELSE 'USA'
			END
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Birth_Date',								101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Hire_Date',								101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Termination_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_Life_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_ADD_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date',		101


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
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
				Do not send term more than once
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutPERAC04UnumESO AS DO
				INNER JOIN ArchiveDataOutPERAC04UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ISNULL(ADO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '')	= 	ISNULL(DO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '')
					AND	ISNULL(ADO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '')	= 	ISNULL(DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NOT NULL
		AND		DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NOT NULL
	END
	

UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS	NULL
AND		CAST(DO.[EE_Termination_Date] AS datetime) < '04/01/2005'


UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutPERAC04UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS	NULL
AND		CAST(DO.[EE_Voluntary_Life_Current_Volume] AS decimal(18, 2)) 	= 	CAST('0' AS decimal(18, 2))
AND		CAST(DO.[EE_Voluntary_ADD_Current_Volume] AS decimal(18, 2)) 	= 	CAST('0' AS decimal(18, 2))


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
		SET @intError = 11

		GOTO ERRORHANDLER
	END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
EXEC sp_br_ZeroPad	@intEmployersID, @intJobsID
					
					
-- Send data in UPPER case
EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'


/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GETDATE(), 101)
WHERE 	[mapJobsID] = @intJobsID


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName',	999


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	[CompletedDateTime] = GetDate(), 
		[LoadSuccess] = 1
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
