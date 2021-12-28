CREATE PROCEDURE stage.sp_Interface_MaryKay_C02_Unum_ESO_Special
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
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 65
SET		@intJobsID 		= 561

exec 	dbo.sp_Interface_MaryKay_C02_Unum_ESO_Special 	@intEmployersID, 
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
	SET 	@intJobsID 			= 671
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
		Additional Mapping
		For eeEventsID = 36 (Termination)
		For any product with option id 99 (opt out) or option id 98 (not eligibile) - 
		do not report volumes and coverage dates:
*************************************************************************/
-- EE_Basic_ADD


-- EE_Voluntary_ADD
UPDATE	DO
SET		[EE_Voluntary_ADD_Current_Volume] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[Volume]
			END,
		[EE_Voluntary_ADD_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageBeginDate]
			END,
		[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode8]							=	PROD.[EmployerKey],
		[OptionBAFFCode8]							=	OPT.[EmployerKey],
		[eeEventID]									=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'8'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'PRT'


-- SP_ADD
UPDATE	DO
SET		[SP_ADD_Current_Volume] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[Volume]
			END,
		[SP_ADD_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageBeginDate]
			END,
		[SP_ADD_Loss_of_Coverage_Date] 		= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode10]					=	PROD.[EmployerKey],
		[OptionBAFFCode10]					=	OPT.[EmployerKey],
		[eeEventID]							=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'10'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'PRT'


-- CH_ADD
UPDATE	DO
SET		[CH_ADD_Current_Volume] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[Volume]
			END,
		[CH_ADD_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageBeginDate]
			END,
		[CH_ADD_Loss_of_Coverage_Date] 		= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode12]					=	PROD.[EmployerKey],
		[OptionBAFFCode12]					=	OPT.[EmployerKey],
		[eeEventID]							=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'12'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'PRT'


-- EE_Basic_Life
UPDATE	DO
SET		[EE_Basic_Life_Volume] 					= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('98') THEN NULL
				ELSE PC.[Volume]
			END,
		[EE_Basic_Life_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('98') THEN NULL
				ELSE PC.[CoverageBeginDate]
			END,
		[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('98') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode13]						=	PROD.[EmployerKey],
		[OptionBAFFCode13]						=	OPT.[EmployerKey],
		[eeEventID]								=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'CNV'


-- EE_Voluntary_Life
UPDATE	DO
SET		[EE_Voluntary_Life_Current_Volume] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('98', '99') THEN NULL
				ELSE PC.[Volume]
			END,
		[EE_Voluntary_Life_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('98', '99') THEN NULL
				ELSE PC.[CoverageChangeDate]
			END,
		[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('98', '99') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode14]							=	PROD.[EmployerKey],
		[OptionBAFFCode14]							=	OPT.[EmployerKey],
		[eeEventID]									=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'PRT'


-- SP_Life
UPDATE	DO
SET		[SP_Life_Current_Volume] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[Volume]
			END,
		[SP_Life_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageChangeDate]
			END,
		[SP_Life_Loss_of_Coverage_Date] 	= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode16]					=	PROD.[EmployerKey],
		[OptionBAFFCode16]					=	OPT.[EmployerKey],
		[eeEventID]							=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'PRT'


-- CH_Life
UPDATE	DO
SET		[CH_Life_Current_Volume] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[Volume]
			END,
		[CH_Life_Effective_Date] 			= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageChangeDate]
			END,
		[CH_Life_Loss_of_Coverage_Date] 	= 	
			CASE
				WHEN PC.[eeEventID] = 36 AND OPT.[EmployerKey] IN ('99') THEN NULL
				ELSE PC.[CoverageEndDate]
			END,
		[ProductBAFFCode18]					=	PROD.[EmployerKey],
		[OptionBAFFCode18]					=	OPT.[EmployerKey],
		[eeEventID]							=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[eeEventID]		=	67
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'PRT'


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


UPDATE	DO
SET		[EE_Voluntary_Life_Current_Volume] = LEFT([EE_Voluntary_Life_Current_Volume], CHARINDEX('.', DO.[EE_Voluntary_Life_Current_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Voluntary_Life_Current_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Voluntary_Life_Current_Volume])	> 	0



UPDATE	DO
SET		[EE_Basic_ADD_Volume] = LEFT([EE_Basic_ADD_Volume], CHARINDEX('.', DO.[EE_Basic_ADD_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Basic_ADD_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Basic_ADD_Volume])	> 	0


UPDATE	DO
SET		[EE_Voluntary_ADD_Current_Volume] = LEFT([EE_Voluntary_ADD_Current_Volume], CHARINDEX('.', DO.[EE_Voluntary_ADD_Current_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Voluntary_ADD_Current_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Voluntary_ADD_Current_Volume])	> 	0


UPDATE	DO
SET		[SP_Life_Current_Volume] = LEFT([SP_Life_Current_Volume], CHARINDEX('.', DO.[SP_Life_Current_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[SP_Life_Current_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[SP_Life_Current_Volume])	> 	0


UPDATE	DO
SET		[SP_ADD_Current_Volume] = LEFT([SP_ADD_Current_Volume], CHARINDEX('.', DO.[SP_ADD_Current_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[SP_ADD_Current_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[SP_ADD_Current_Volume])	> 	0


UPDATE	DO
SET		[CH_Life_Current_Volume] = LEFT([CH_Life_Current_Volume], CHARINDEX('.', DO.[CH_Life_Current_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[CH_Life_Current_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[CH_Life_Current_Volume])	> 	0


UPDATE	DO
SET		[CH_ADD_Current_Volume] = LEFT([CH_ADD_Current_Volume], CHARINDEX('.', DO.[CH_ADD_Current_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[CH_ADD_Current_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[CH_ADD_Current_Volume])	> 	0


/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_Country] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				ELSE 'USA'
			END
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Country]	IS 	NOT NULL


UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				ELSE 'USA'
			END
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Country]	IS 	NULL


/*************************************************************************
		EE_Termination_Date
*************************************************************************/
UPDATE	DO
SET 	[EE_Termination_Date]	=	
			CASE
				WHEN DO.[eeEventID] = 22 THEN P.[ClassDate]
				WHEN DO.[eeEventID] = 36 THEN P.[TerminationDate]
				ELSE NULL
			END
FROM 	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	DO.[mapJobsID]
									AND	P.[MapperID]	=	DO.[MapperID]
WHERE 	DO.[mapJobsID] 			= 	@intJobsID 


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Birth_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Hire_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Effective_Date',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_LTC_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_LTC_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Loss_of_Coverage_Date',			101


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
											@vcAdditionalClause	= 
												'
													AND A.[Service_Indicator]	=	B.[Service_Indicator]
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
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode13]	= 	DO.[ProductBAFFCode13]
					AND	ISNULL(ADO.[EE_Basic_Life_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[EE_Basic_Life_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode13] IS NOT NULL
		AND		DO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode14]	= 	DO.[ProductBAFFCode14]
					AND	ISNULL(ADO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode14] IS NOT NULL
		AND		DO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode8]	= 	DO.[ProductBAFFCode8]
					AND	ISNULL(ADO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode8] IS NOT NULL
		AND		DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode16]	= 	DO.[ProductBAFFCode16]
					AND	ISNULL(ADO.[SP_Life_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[SP_Life_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode16] IS NOT NULL
		AND		DO.[SP_Life_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode10]	= 	DO.[ProductBAFFCode10]
					AND	ISNULL(ADO.[SP_ADD_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[SP_ADD_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode10] IS NOT NULL
		AND		DO.[SP_ADD_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode18]	= 	DO.[ProductBAFFCode18]
					AND	ISNULL(ADO.[CH_Life_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[CH_Life_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode18] IS NOT NULL
		AND		DO.[CH_Life_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 			= 	DO.[MapperID]
					AND	ADO.[ErrorFlag] 		IS	NULL
					AND	ADO.[ProductBAFFCode12]	= 	DO.[ProductBAFFCode12]
					AND	ISNULL(ADO.[CH_ADD_Loss_of_Coverage_Date], '')		= 	ISNULL(DO.[CH_ADD_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode12] IS NOT NULL
		AND		DO.[CH_ADD_Loss_of_Coverage_Date] IS NOT NULL
	END
	

/*************************************************************************
		Connie Chang <cchang>, 2/7/2005: 
		We are getting closer. On the Port file -- if the person did not have a 
		particular option (i.e. volume = 0) then leave the fields associated with 
		that product blank. You do not need to report the 0 volume.
		Connie Chang <cchang>, 2/16/2005:
		Also, only report coverages that end in the current Plan year (starting 1/1/2005).
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] 					= 	NULL,
		[EE_Basic_Life_Effective_Date] 			= 	NULL,
		[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([EE_Basic_Life_Volume], '0') = '0'
OR		(
			[EE_Basic_Life_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([EE_Basic_Life_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


UPDATE	DO
SET		[EE_Voluntary_Life_Current_Volume] 			= 	NULL,
		[EE_Voluntary_Life_Effective_Date] 			= 	NULL,
		[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([EE_Voluntary_Life_Current_Volume], '0') = '0'
OR		(
			[EE_Voluntary_Life_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([EE_Voluntary_Life_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


UPDATE	DO
SET		[EE_Voluntary_ADD_Current_Volume] 			= 	NULL,
		[EE_Voluntary_ADD_Effective_Date] 			= 	NULL,
		[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([EE_Voluntary_ADD_Current_Volume], '0') = '0'
OR		(
			[EE_Voluntary_ADD_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([EE_Voluntary_ADD_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


UPDATE	DO
SET		[SP_Life_Current_Volume] 			= 	NULL,
		[SP_Life_Effective_Date] 			= 	NULL,
		[SP_Life_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([SP_Life_Current_Volume], '0') = '0'
OR		(
			[SP_Life_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([SP_Life_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


UPDATE	DO
SET		[SP_ADD_Current_Volume] 		= 	NULL,
		[SP_ADD_Effective_Date] 		= 	NULL,
		[SP_ADD_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([SP_ADD_Current_Volume], '0') = '0'
OR		(
			[SP_ADD_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([SP_ADD_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


UPDATE	DO
SET		[CH_Life_Current_Volume] 			= 	NULL,
		[CH_Life_Effective_Date] 			= 	NULL,
		[CH_Life_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([CH_Life_Current_Volume], '0') = '0'
OR		(
			[CH_Life_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([CH_Life_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


UPDATE	DO
SET		[CH_ADD_Current_Volume] 		= 	NULL,
		[CH_ADD_Effective_Date] 		= 	NULL,
		[CH_ADD_Loss_of_Coverage_Date] 	= 	NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		ISNULL([CH_ADD_Current_Volume], '0') = '0'
OR		(
			[CH_ADD_Loss_of_Coverage_Date]	IS 	NOT	NULL AND
			YEAR([CH_ADD_Loss_of_Coverage_Date]) < YEAR(GETDATE())
		)


/*************************************************************************
		If all CNV products information are not populated, do not send
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 7
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		[Service_Indicator]	=	'CNV'
AND		[EE_Basic_Life_Loss_of_Coverage_Date] 	IS NULL


/*************************************************************************
		If all PRT products information are not populated, do not send
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 8
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		[Service_Indicator]	=	'PRT'
AND		[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	IS NULL		--	8
AND		[SP_ADD_Loss_of_Coverage_Date] 				IS NULL		--	10
AND		[CH_ADD_Loss_of_Coverage_Date] 				IS NULL		-- 	12
AND		[EE_Voluntary_Life_Loss_of_Coverage_Date]	IS NULL		-- 	14
AND		[SP_Life_Loss_of_Coverage_Date] 			IS NULL		--	16
AND		[CH_Life_Loss_of_Coverage_Date] 			IS NULL		--	18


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
