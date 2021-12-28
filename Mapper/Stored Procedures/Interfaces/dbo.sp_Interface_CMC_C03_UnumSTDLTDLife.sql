   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_CMC_C03_UnumSTDLTDLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_CMC_C03_UnumSTDLTDLife]
GO



CREATE PROCEDURE [dbo].[sp_Interface_CMC_C03_UnumSTDLTDLife]
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Unum STD, LTD, Basic Life + AD&D feed to Unum for CMC

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		02/24/2006

History:	Richard W Collins		02/24/2006		Created		TD #1007 (BAEDI)

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 85
SET			@intJobsID 		= 854

exec 		sp_Interface_CMC_C03_UnumSTDLTDLife 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 85
	SET 	@intJobsID 			= 854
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


/***********************************************************
	Save Coverage Begin Date for Product 5 STD 
***********************************************************/
UPDATE	DO	
SET		[Product5CoverageBeginDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCMCC03UnumSTDLTDLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('5')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID

/***********************************************************
	Save Coverage Begin Date for Product 6 LTD
***********************************************************/
UPDATE	DO	
SET		[Product6CoverageBeginDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCMCC03UnumSTDLTDLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('6')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID

/***********************************************************
	Save Coverage Begin Date for Product 13 Basic Life and AD&D
***********************************************************/
UPDATE	DO	
SET		[Product13CoverageBeginDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCMCC03UnumSTDLTDLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('13')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID

/***********************************************************
	Populate TermDate with the greatest Coverage End date if Termed (TE or CT) for all Products 5, 6, 13
***********************************************************/
/*
CREATE TABLE #tmpTermDate
(
	PersonsID int,
	TermDate datetime
)

INSERT INTO #tmpTermDate
SELECT DO.[PersonsID], Max(PC.[CoverageEndDate]) as MaxTermDate
FROM	DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 			=	P.[mapJobsID] 
											AND		PC.[EmployersID] 		=	P.[EmployersID]
											AND 	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID]		= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 		= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]		in	('5','6','13')
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
											AND		OPT.[EmployerKey]		=	'1'
WHERE	DO.[mapJobsID]	=	@intJobsID
GROUP BY
		DO.[PersonsID]



UPDATE	DO
SET		[TermDate] =	t.TermDate
FROM	DataOutCMCC03UnumSTDLTDLife DO
			INNER JOIN	#tmpTermDate AS t	
					ON		t.[PersonsID]			=	DO.[PersonsID]

WHERE	DO.[mapJobsID]	=	@intJobsID
AND		DO.[TermReason] = 'TE'

DROP TABLE #tmpTermDate		
*/

/***********************************************************
	Effective Date Logic
		Class = 1100
***********************************************************/
UPDATE		DO
SET			[EffectiveDate] =	dbo.mapMaxDate(PC5.[CoverageChangeDate],PC13.[CoverageChangeDate])
FROM		DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC5
											ON 		PC5.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC5.[EmployersID] 		=	P.[EmployersID]
											AND 	PC5.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD5
											ON  	PROD5.[EmployersID]		= 	PC5.[EmployersID]
											AND 	PROD5.[ProductsID] 		= 	PC5.[ProductsID]
											AND		PROD5.[EmployerKey]		=	'5'
				INNER JOIN camOptions AS OPT5
											ON  	OPT5.[EmployersID] 		= 	PC5.[EmployersID]
											AND 	OPT5.[ProductsID] 		= 	PC5.[ProductsID]
											AND 	OPT5.[OptionsID] 		= 	PC5.[OptionsID]
											AND		OPT5.[EmployerKey]		=	'1'
				INNER JOIN PersonCoverage50 AS PC13
											ON 		PC13.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC13.[EmployersID]	 	=	P.[EmployersID]
											AND 	PC13.[PersonsID] 		= 	P.[PersonsID]							
				INNER JOIN camProducts AS PROD13
											ON  	PROD13.[EmployersID]	= 	PC13.[EmployersID]
											AND 	PROD13.[ProductsID] 	= 	PC13.[ProductsID]
											AND		PROD13.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT13
											ON  	OPT13.[EmployersID] 	= 	PC13.[EmployersID]
											AND 	OPT13.[ProductsID] 		= 	PC13.[ProductsID]
											AND 	OPT13.[OptionsID] 		= 	PC13.[OptionsID]
											AND		OPT13.[EmployerKey]		=	'1'
WHERE		DO.[mapJobsID] 	= 	@intJobsID
AND			DO.[Class] 		=	'1100'


/***********************************************************
	Effective Date Logic
		Class = 1101
***********************************************************/
UPDATE		DO
SET			[EffectiveDate] =	dbo.mapMax3Date(PC5.[CoverageChangeDate],PC6.[CoverageChangeDate],PC13.[CoverageChangeDate])
FROM		DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC5
											ON 		PC5.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC5.[EmployersID] 		=	P.[EmployersID]
											AND 	PC5.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD5
											ON  	PROD5.[EmployersID]		= 	PC5.[EmployersID]
											AND 	PROD5.[ProductsID] 		= 	PC5.[ProductsID]
											AND		PROD5.[EmployerKey]		=	'5'
				INNER JOIN camOptions AS OPT5
											ON  	OPT5.[EmployersID] 		= 	PC5.[EmployersID]
											AND 	OPT5.[ProductsID] 		= 	PC5.[ProductsID]
											AND 	OPT5.[OptionsID] 		= 	PC5.[OptionsID]
											AND		OPT5.[EmployerKey]		=	'1'
				INNER JOIN PersonCoverage50 AS PC6
											ON 		PC6.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC6.[EmployersID] 		=	P.[EmployersID]
											AND 	PC6.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD6
											ON  	PROD6.[EmployersID]		= 	PC6.[EmployersID]
											AND 	PROD6.[ProductsID] 		= 	PC6.[ProductsID]
											AND		PROD6.[EmployerKey]		=	'6'
				INNER JOIN camOptions AS OPT6
											ON  	OPT6.[EmployersID] 		= 	PC6.[EmployersID]
											AND 	OPT6.[ProductsID] 		= 	PC6.[ProductsID]
											AND 	OPT6.[OptionsID] 		= 	PC6.[OptionsID]
											AND		OPT6.[EmployerKey]		=	'1'

				INNER JOIN PersonCoverage50 AS PC13
											ON 		PC13.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC13.[EmployersID]	 	=	P.[EmployersID]
											AND 	PC13.[PersonsID] 		= 	P.[PersonsID]							
				INNER JOIN camProducts AS PROD13
											ON  	PROD13.[EmployersID]	= 	PC13.[EmployersID]
											AND 	PROD13.[ProductsID] 	= 	PC13.[ProductsID]
											AND		PROD13.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT13
											ON  	OPT13.[EmployersID] 	= 	PC13.[EmployersID]
											AND 	OPT13.[ProductsID] 		= 	PC13.[ProductsID]
											AND 	OPT13.[OptionsID] 		= 	PC13.[OptionsID]
											AND		OPT13.[EmployerKey]		=	'1'
WHERE		DO.[mapJobsID] 	= 	@intJobsID
AND			DO.[Class] 		=	'1101'


/***********************************************************
	Add Type - Fill in with 'O' if this is a rehire
	Rehire is defined as having a termination record previous 
	file which has a termination date of less than 30 days from 
	the current date.
***********************************************************/
UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	ArchiveDataOutCMCC03UnumSTDLTDLife AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) > DateAdd(d,-30,getdate())		


/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOH',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOB',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'TermDate',	101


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
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END
			
		/*********************************************
			For Employee Termination update TermDate with Persons TerminationDate
		*********************************************/	
		UPDATE		DO
		SET			[TermDate]	=	P.[TerminationDate]
		FROM		DataOutCMCC03UnumSTDLTDLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 13, 16)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NULL
		
		/***********************************************************
			Save Coverage End Date for Product 5 STD Termed records
		***********************************************************/
		UPDATE	DO	
		SET		[Product5TermDate]		=	PC.[CoverageEndDate]
		FROM	DataOutCMCC03UnumSTDLTDLife	DO
				INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	in	('5')
				INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	in	('1')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		
		/***********************************************************
			Save Coverage End Date for Product 6 LTD Termed records
		***********************************************************/
		UPDATE	DO	
		SET		[Product6TermDate]				=	PC.[CoverageEndDate]
		FROM	DataOutCMCC03UnumSTDLTDLife	DO
				INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	in	('6')
				INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	in	('1')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		
		/***********************************************************
			Save Coverage End Date for Product 13 Basic Life and AD&D Termed records
		***********************************************************/
		UPDATE	DO	
		SET		[Product13TermDate]					=	PC.[CoverageEndDate]
		FROM	DataOutCMCC03UnumSTDLTDLife	DO
				INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	in	('13')
				INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	in	('1')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
				
		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		
		-- Product 5  STD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag5',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 5,					-- CompareChanges 
													@intFileFormatsID		= 634,					-- mapFileFormatsID 
													@intTablesID			= 623,					-- mapTablesID	
													@intAddBackTerm			= 1
		
		-- Product 6  LTD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag6',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 6,					-- CompareChanges 
													@intFileFormatsID		= 634,					-- mapFileFormatsID 
													@intTablesID			= 623,					-- mapTablesID	
													@intAddBackTerm			= 1
													
		-- Product 13  LTD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag13',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 13,					-- CompareChanges 
													@intFileFormatsID		= 634,					-- mapFileFormatsID 
													@intTablesID			= 623,					-- mapTablesID	
													@intAddBackTerm			= 1										
													
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC03UnumSTDLTDLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product5TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '5',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag5',
									@intNeverUseEmployerKey = 1	
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC03UnumSTDLTDLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product6TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag6',
									@intNeverUseEmployerKey = 1			
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC03UnumSTDLTDLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product13TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '13',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag13',
									@intNeverUseEmployerKey = 1
									
		
																														
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary2Value]
		FROM		DataOutCMCC03UnumSTDLTDLife	DO
					INNER JOIN Persons50 AS P				
															ON	P.[mapJobsID]		=	DO.[mapJobsID]
															AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
															ON	PSV.[mapJobsID]		=	P.[mapJobsID]
															AND	PSV.[EmployersID]	=	P.[EmployersID]
															AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		
		/***********************************************************
			Populate the TermDate if all active coverages are termed
		***********************************************************/
		DECLARE @varEffectiveDateFieldNames as varchar(2000)
		DECLARE @varCoverageEndDateFieldNames as varchar(2000)
		
		SET		@varEffectiveDateFieldNames 	= 'Product5CoverageBeginDate,Product6CoverageBeginDate,Product13CoverageBeginDate'
		SET		@varCoverageEndDateFieldNames 	= 'Product5TermDate,Product6TermDate,Product13TermDate'
		
		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutCMCC03UnumSTDLTDLife',			-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															3,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date

		/**********************************************************************************************	
					Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
		**********************************************************************************************/
		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	'TE'
		FROM		DataOutCMCC03UnumSTDLTDLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 13, 16)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		
		
		/**********************************************************************************************	
						Update Term Reason for records added back from archive
						due to class change to from an eligible to ineligible class
						Additional Information will hold the original unmapped ClassID
		**********************************************************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'CT'
		FROM		DataOutCMCC03UnumSTDLTDLife DO
					INNER JOIN	ArchiveDataOutCMCC03UnumSTDLTDLife AS ADO	
												ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
												AND		ADO.[MapperID]	=	DO.[MapperID]
												AND		ADO.[AdditionalInformation]	in ('1','4','8','29') 	--Eligible Classes 
					INNER JOIN Persons50 AS P				
												ON		P.[mapJobsID]	=	DO.[mapJobsID]
												AND		P.[PersonsID]	=	DO.[PersonsID]							
												AND		P.[eeClassID] in (30,31)		-- Ineligible Class
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		
		
		/***********************************************************
			Add Type - Fill in with 'O' if this is a rehire
			Rehire is defined as having a termination record previous 
			file which has a termination date of less than 30 days from 
			the hire date.
		***********************************************************/
		UPDATE		DO
		SET			[AddType] =	'O'
		FROM		DataOutCMCC03UnumSTDLTDLife DO
						INNER JOIN	ArchiveDataOutCMCC03UnumSTDLTDLife AS ADO	
													ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
													AND		ADO.[MapperID]		=		DO.[MapperID]
						INNER JOIN	Persons50 P 	
													ON		P.[mapJobsID]		=		DO.[mapJobsID]
													AND		P.[PersonsID]		=		DO.[PersonsID]					
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			ADO.[TermDate] IS NOT NULL
		AND			Cast(ADO.[TermDate] as datetime) > DateAdd(d,-30,P.[HireDate])		
		
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOH',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOB',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'TermDate',	101
		
		/**********************************************************************************************	
		--				Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutCMCC03UnumSTDLTDLife DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutCMCC03UnumSTDLTDLife',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
	END
	

	
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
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
	Populate eEnroll2 on 1st record only
*************************************************************************/

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	
		

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/
--UPDATE FILENAME

UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 101)
WHERE 	mapJobsID = @intJobsID

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName',	997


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

