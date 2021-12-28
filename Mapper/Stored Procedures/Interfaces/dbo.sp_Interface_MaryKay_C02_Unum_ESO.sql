create procedure stage.sp_Interface_MaryKay_C02_Unum_ESO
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

Authors	:	Thuy Bui				10/22/2004

History:	Thuy Bui				10/22/2004	Created

			Thuy Bui				10/25/2004	For any product with option id 99 (opt out) - 
												do not need to report volumes and coverage dates. (I will update ISD.)

			Thuy Bui				12/27/2004	Document Revision # 2005.01
												Created By: Connie J. Chang
												On: 12/17/2004
												Details: Interface needs to create 2 separate files one for port and one 
												for convert.  Also, adding logic for class change event.  Updated email 
												addresses.

			Thuy Bui				01/20/2005	Document Revision # 2005.04
												Created By: Connie J. Chang
												On: 1/18/2005
												Details:  Updated inclusion/exclusion criteria for class change event.  
												Also updated fields on the record layout.  The file should be report the 
												volumes and dates for the coverages that were lost due to termination or 
												class change event.  Do not need to report product id 7 volumes or dates.
												Updated EE termination date logic to populate with EventDate.

			Thuy Bui				02/07/2005	Connie Chang <cchang>, 2/7/2005: 
												We are getting closer. On the Port file -- if the person did not have a 
												particular option (i.e. volume = 0) then leave the fields associated with 
												that product blank. You do not need to report the 0 volume.
												
			Richard W Collins		04/07/2005	Commmented out code setting filename to date per TD #3740
			
			Thuy Bui				04/13/2005	There are now 2 interfaces: C02 for CNV & C06 for PRT
			
			Richard W Collins		07/08/2005	Added the following logic per TD #4362
												* For eeEventID 22, if current class id is 1, 2, 3, 4, 5 or 6, then do not include them on the file.
												
			Thuy Bui				11/14/2005	TD #491 - MKI-C02-Port file to ESO: Logic update, must be done before H01 can load
												Per ESO only product 13 will be sent, ISD reflects that and also how to assign the Coverage End Date fields.
												
			Thuy Bui				11/15/2005	Per conversation w/ Eric, remove all reference w/ regard to event id												
			
			Thuy Bui				11/16/2005	A complete overhaul of the interface according to the new ISD rev 2005.18
			
			Thuy Bui				11/18/2005	Modified logic according to the new ISD rev 2005.19
			
			Richard W Collins		02/14/2006	TD #1081, Added code to address the issue where Termination dates not showing for some records.
			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 65
SET		@intJobsID 		= 677

exec 	dbo.sp_Interface_MaryKay_C02_Unum_ESO 	@intEmployersID, 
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
	SET 	@intEmployersID 	= 65
	SET 	@intJobsID 			= 677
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
		Award AD&D
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_ADD_Volume] 					= 	PC.[Volume],
		[EE_Basic_ADD_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode7]						=	PROD.[EmployerKey],
		[OptionBAFFCode7]						=	OPT.[EmployerKey],
		[eeEventID]								=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'7'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'CNV'


/*************************************************************************
		Award Life
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] 					= 	PC.[Volume],
		[EE_Basic_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode13]						=	PROD.[EmployerKey],
		[OptionBAFFCode13]						=	OPT.[EmployerKey],
		[eeEventID]								=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'CNV'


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
		EE_Salary
*************************************************************************/
UPDATE	DO
SET		[EE_Salary] = LEFT([EE_Salary], CHARINDEX('.', DO.[EE_Salary]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Salary]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Salary])	> 	0


/*************************************************************************
		Volume
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] = LEFT([EE_Basic_Life_Volume], CHARINDEX('.', DO.[EE_Basic_Life_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Basic_Life_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Basic_Life_Volume])	> 	0


/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN [EE_Country]
				ELSE 'USA'
			END
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Birth_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Hire_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',	101


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
				TD #1081 - Modified @vcAdditionalClause to include Product 7 and 13
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
													AND A.[Service_Indicator]	=	B.[Service_Indicator]
													AND ISNULL(A.[ProductBAFFCode7], '''')   = ISNULL(B.[ProductBAFFCode7], '''')
                									AND ISNULL(A.[ProductBAFFCode13], '''')  = ISNULL(B.[ProductBAFFCode13], '''')

												',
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
				Customized change tracking
		**********************************************************************************************/
		/*************************************************************************
				Update Award AD&D information when a person coverage end date changed 
				from empty to a valid date
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_ADD_Volume] 					= 	ADO.[EE_Basic_ADD_Volume],
				[EE_Basic_ADD_Effective_Date] 			= 	ADO.[EE_Basic_ADD_Effective_Date],
				[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	CONVERT(varchar, PC.[CoverageEndDate], 101),
				[EE_Termination_Date]					= 	CONVERT(varchar, PC.[CoverageEndDate], 101),
				[ActionFlag]							=   'C'
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN PersonCoverage50 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD					ON	PROD.[ProductsID]	=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]	=	'7'
				INNER JOIN camOptions		AS OPT					ON	OPT.[ProductsID]	=	PC.[ProductsID]
																	AND	OPT.[OptionsID]		=	PC.[OptionsID]
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]		=	DO.[MapperID]
																	AND	ISNULL(ADO.[ProductBAFFCode7], '')	= ISNULL(DO.[ProductBAFFCode7], '')
																	AND	ADO.[Service_Indicator]	=	DO.[Service_Indicator]	
																	AND	ADO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NULL
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[Service_Indicator]	=	'CNV'
		AND		DO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NOT NULL


		/*************************************************************************
				Update Award Life information when a person changed option or
				when coverage end date changed from empty to a valid date per 
				Inclusion/Exclusion criteria
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_Life_Volume] 					= 	ADO.[EE_Basic_Life_Volume],
				[EE_Basic_Life_Effective_Date] 			= 	ADO.[EE_Basic_Life_Effective_Date],
				[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)),
				[EE_Termination_Date]					= 	ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)),
				[ActionFlag]							=	'C'
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN PersonCoverage50 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD					ON	PROD.[ProductsID]	=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]	=	'13'
				INNER JOIN camOptions		AS OPT					ON	OPT.[ProductsID]	=	PC.[ProductsID]
																	AND	OPT.[OptionsID]		=	PC.[OptionsID]
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]		=	DO.[MapperID]
																	AND	ISNULL(ADO.[ProductBAFFCode13], '')	= ISNULL(DO.[ProductBAFFCode13], '')
																	AND	ADO.[Service_Indicator]	=	DO.[Service_Indicator]	
																	AND	(
																			(
																				ISNULL(ADO.[OptionBAFFCode13], '') IN ('1', '2', '3', '4', '5', '6')	AND		
																				ISNULL(DO.[OptionBAFFCode13], '') = '98'
																			) OR
																			(
																				ISNULL(ADO.[OptionBAFFCode13], '') IN ('1', '2', '3', '4', '5', '6')	AND		
																				ISNULL(DO.[OptionBAFFCode13], '') IN ('1', '2', '3', '4', '5', '6')		AND		
																				ADO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NULL						AND	
																				DO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL						
																			)
																		)
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[Service_Indicator]	=	'CNV'


		/*************************************************************************
				TD #1081
				
				Update Award Life or AD&D EE_Termination_Date when a person has an event 22 or 36 and 
				previously had an event other than 22 or 36 (record marked as new)
				
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Termination_Date]					= 	ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101))
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN PersonCoverage50 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD					ON	PROD.[ProductsID]	=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]	IN	('7','13')
				INNER JOIN camOptions		AS OPT					ON	OPT.[ProductsID]	=	PC.[ProductsID]
																	AND	OPT.[OptionsID]		=	PC.[OptionsID]
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[Service_Indicator]	=	'CNV'
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[ErrorFlag] IS NULL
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
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 		= 	DO.[MapperID]
																	AND	ADO.[ErrorFlag] 	IS	NULL
																	AND	ADO.[ProductBAFFCode7] IS NOT NULL
																	AND	ADO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NOT NULL
																	AND	ISNULL(ADO.[ProductBAFFCode7], '')	= 	ISNULL(DO.[ProductBAFFCode7], '')
																	AND	ISNULL(ADO.[EE_Basic_ADD_Loss_of_Coverage_Date], '')	= 	ISNULL(DO.[EE_Basic_ADD_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode7] IS NOT NULL
		AND		DO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 	= 	DO.[MapperID]
																		AND	ADO.[ErrorFlag] IS	NULL
																		AND	ADO.[ProductBAFFCode13] IS NOT NULL
																		AND	ADO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL
																		AND	ISNULL(ADO.[ProductBAFFCode13], '')		= 	ISNULL(DO.[ProductBAFFCode13], '')
																		AND	ISNULL(ADO.[EE_Basic_Life_Loss_of_Coverage_Date], '')	= 	ISNULL(DO.[EE_Basic_Life_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode13] IS NOT NULL
		AND		DO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',	101

EXEC sp_br_RoundToWholeNumber	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Volume'
EXEC sp_br_RoundToWholeNumber	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Volume'


/**********************************************************************************************	
		Do not send data if the both of the products volume and loss of coverage date are nulls
		We need to do it here so we can archive the previous information
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS	NULL
AND		(
			(
				ISNULL(DO.[EE_Basic_ADD_Volume], '0') 	= '0'	AND
				ISNULL(DO.[EE_Basic_Life_Volume], '0') 	= '0'		
			) OR
			(
				[EE_Basic_Life_Loss_of_Coverage_Date] 	IS NULL AND 
				[EE_Basic_ADD_Loss_of_Coverage_Date] 	IS NULL
			)
		)
		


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


/**********************************************************************************************	
		Do not send data of that product if the either of the product volume is 0 or null
**********************************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] = NULL,
		[EE_Basic_Life_Effective_Date] = NULL,
		[EE_Basic_Life_Loss_of_Coverage_Date] = NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		(
			ISNULL(DO.[EE_Basic_Life_Volume], '0') = '0' OR
			[EE_Basic_Life_Loss_of_Coverage_Date] IS NULL
		)


UPDATE	DO
SET		[EE_Basic_ADD_Volume] = NULL,
		[EE_Basic_ADD_Effective_Date] = NULL,
		[EE_Basic_ADD_Loss_of_Coverage_Date] = NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		(
			ISNULL(DO.[EE_Basic_ADD_Volume], '0') = '0'	OR
			[EE_Basic_ADD_Loss_of_Coverage_Date] IS NULL
		)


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
/*
UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GETDATE(), 101)
WHERE 	[mapJobsID] = @intJobsID
*/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName',	999


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	[CompletedDateTime] = 	GetDate(), 
		[LoadSuccess] 		= 	1
WHERE 	mapFileLoadLogID 	=	 @intLogLoadID	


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
