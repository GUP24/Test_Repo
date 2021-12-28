   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Friedkin_P01_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Friedkin_P01_Payroll]
GO



CREATE PROCEDURE [dbo].[sp_Interface_Friedkin_P01_Payroll]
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

Authors	:	Thuy Bui				Created			12/02/2005

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 80
SET		@intJobsID 		= 807

exec 	dbo.sp_Interface_Friedkin_P01_Payroll 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 80
	SET 	@intJobsID 			= 807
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

									
EXEC sp_br_Delete_Duplicate_Pending_Coverage_Records		@intEmployersID, 
															@intJobsID								
									
--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
Consolidate Pending Coverages for EOI
*************************************************************************/

EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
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
		Add Flex Credit record for product 14
*************************************************************************/
/************************************************************
		Insert the  Data into  -- DataOutFriedkinP01Payroll --
************************************************************/
INSERT	INTO DataOutFriedkinP01Payroll
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSSN],
		[EmployeeFullName],
		[RunDate],
		[EffectiveStartDate],
		[EffectiveEndDate],
		[ElementName],
		[Value1],
		[Value2],
		[Value3],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[EmployeeSSN],                                                  -- [EmployeeSSN]
				P.[EmployeeFullName],                                             -- [EmployeeFullName]
				P.[RunDate],                                                      -- [RunDate]
				P.[EffectiveStartDate],                                           -- [EffectiveStartDate]
				P.[EffectiveEndDate],                                             -- [EffectiveEndDate]
				'142',                                                  		-- [ElementName]
				P.[Value1],                                                       -- [Value1]
				P.[Value2],                                                       -- [Value2]
				P.[Value3],                                                       -- [Value3]
				'142',                                              				-- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				P.[AdditionalInformation],                                        -- [AdditionalInformation]
				P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutFriedkinP01Payroll P 
		WHERE	[mapJobsID] = @intJobsID
		AND		[ProductBAFFCode] = '14'
		AND		[ErrorFlag] IS NULL
		)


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
		Value1
*************************************************************************/
UPDATE	DO
SET		[Value1] = 
			CASE 
				WHEN [ProductBAFFCode] = '16' 	AND [OptionBAFFCode] = '1' THEN '$5,000.00'
				WHEN [ProductBAFFCode] = '16' 	AND [OptionBAFFCode] = '2' THEN '$10,000.00'
				WHEN [ProductBAFFCode] = '16' 	AND [OptionBAFFCode] = '3' THEN '$20,000.00'
				WHEN [ProductBAFFCode] = '16' 	AND [OptionBAFFCode] = '4' THEN '$30,000.00'
				WHEN [ProductBAFFCode] = '16' 	AND [OptionBAFFCode] = '5' THEN '$40,000.00'
				WHEN [ProductBAFFCode] = '16' 	AND [OptionBAFFCode] = '6' THEN '$50,000.00'
				WHEN [ProductBAFFCode] = '14' 	AND [OptionBAFFCode] = '1' THEN '1 x'
				WHEN [ProductBAFFCode] = '14' 	AND [OptionBAFFCode] = '2' THEN '2 x'
				WHEN [ProductBAFFCode] = '14' 	AND [OptionBAFFCode] = '3' THEN '3 x'
				WHEN [ProductBAFFCode] = '14' 	AND [OptionBAFFCode] = '4' THEN '4 x'
				WHEN [ProductBAFFCode] = '14' 	AND [OptionBAFFCode] = '5' THEN '5 x'
				WHEN [ProductBAFFCode] = '142' 	AND [CampuseeCoverageLevelsID] = '10' THEN 'Smoker'
				WHEN [ProductBAFFCode] = '142' 	AND [CampuseeCoverageLevelsID] = '11' THEN 'Non-smoker'
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL


/*************************************************************************
		Value2
*************************************************************************/
UPDATE	DO
SET		[Value2] = 
			CASE 
				WHEN [ProductBAFFCode] = '8' AND [CampuseeCoverageLevelsID] = '1' THEN 'Employee Only'
				WHEN [ProductBAFFCode] = '8' AND [CampuseeCoverageLevelsID] = '8' THEN 'Employee and Family'
				WHEN [ProductBAFFCode] = '142' THEN 'Approved'  
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL


/*************************************************************************
		Update Value2 for Flex Credit to Pending, if not Approved if a record
		exists in the Pending Table for Product 14
*************************************************************************/
UPDATE	DO
SET		[Value2] = CASE WHEN PPC.[eeApprovalFlagID] = 2 THEN 'Pending'  -- Add only if a record does not exist in Pending Table
						WHEN PPC.[eeApprovalFlagID] = 4 THEN 'Not Approved'  -- Add only if a record does not exist in Pending Table
					END	
FROM	DataOutFriedkinP01Payroll AS DO
		INNER JOIN PendingPersCoverage50 PPC 	ON		DO.[mapJobsID] 				= 	PPC.[mapJobsID]
												AND		DO.[PersonsID]				=	PPC.[PersonsID]
												AND		DO.[ProductBAFFCode] 		= '142'
		INNER JOIN camProducts AS PROD			ON 		PROD.[EmployersID] 			= 	PPC.[EmployersID]
												AND		PROD.[ProductsID] 			= 	PPC.[ProductsID]
												AND		PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions AS OPT			ON 		OPT.[EmployersID] 			= 	PPC.[EmployersID]
												AND		OPT.[ProductsID]			= 	PPC.[ProductsID]
												AND 	OPT.[OptionsID] 			= 	PPC.[OptionsID]
												
WHERE	DO.[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL




/*************************************************************************
		Value3
*************************************************************************/
UPDATE	DO
SET		[Value3] = 
			CASE 
				WHEN [ProductBAFFCode] = '18' AND [OptionBAFFCode] = '1' THEN '$2,000'
				WHEN [ProductBAFFCode] = '18' AND [OptionBAFFCode] = '2' THEN '$5,000'
				WHEN [ProductBAFFCode] = '18' AND [OptionBAFFCode] = '3' THEN '$10,000'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '1' THEN '50,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '2' THEN '100,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '3' THEN '200,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '4' THEN '300,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '5' THEN '400,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '6' THEN '500,000 Coverage Level'
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/
UPDATE	DO
SET		[EffectiveStartDate] = dbo.mapMaxDate(
												CAST([CoverageBeginDate] 	AS datetime), 
												CAST([CoverageChangeDate] 	AS datetime)
											)
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


-- EXEC [dbo].[sp_br_ReplaceField] @intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll', 'EmployeeSSN', '-', ' ', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll', 'RunDate',			113
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll', 'EffectiveStartDate',	113
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll', 'EffectiveEndDate',	113


-- Only need dd-mon-yyyy
UPDATE	DO
SET		[RunDate] = REPLACE(LEFT([RunDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EffectiveStartDate] = REPLACE(LEFT([EffectiveStartDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EffectiveEndDate] = REPLACE(LEFT([EffectiveEndDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		Error Out all old Pending records if there are more than 1
*************************************************************************/
CREATE TABLE #Pending
(
	PersonsCoverageID int,
	DataChangeDate datetime
)

Insert into #Pending
select PersonsCoverageID,Max(DataChangeDate)
from ConsolidatedPendingPersCoverage50
where mapJobsID = @intJobsID
group by PersonsCoverageID
having count(PersonsCoverageID) > 1

-- Mark the latest Pending record with 1 in the process order
UPDATE	DO
SET		ProcessOrder = 1
FROM	DataOutFriedkinP01Payroll DO
		INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]  		= 	DO.[ProductBAFFCOde]
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[EmployerKey] 			= 	DO.[OptionBAFFCode]
		INNER JOIN #Pending AS Pend				ON 	Pend.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
												AND	Pend.[DataChangeDate] 		= 	Cast(DO.[AdditionalInformation] as datetime)
WHERE	P.[mapJobsID] = @intJobsID 

-- Error out all DO records without a 1 in the process order which are old
UPDATE	DO
SET		ErrorFlag = '4'
from DataOutFriedkinP01Payroll DO
inner join DataOutFriedkinP01Payroll DO2 ON DO.[mapJobsID] = DO.[mapJobsID]
					 and DO2.[PersonsID] = DO.[PersonsID]
					 AND DO2.[ProductBAFFCode] = DO.[ProductBAFFCode]
					 AND DO2.[ProductBAFFCode] IN ('8', '14', '16', '18', '142')
					 AND DO2.[ProcessOrder] = 1
WHERE	DO.[mapJobsID] = @intJobsID 
AND   	DO.[ProcessOrder] = 0


DROP TABLE #Pending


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
													AND A.[ProductBAFFCode] 	= 	B.[ProductBAFFCode]
													AND	A.[ProductBAFFCode]		IN	(''8'', ''14'', ''16'', ''18'', ''142'')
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
									@varTableName			= 'DataOutFriedkinP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '8',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutFriedkinP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutFriedkinP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutFriedkinP01Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113




		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutFriedkinP01Payroll',
									@vcColumnName	= 'EffectiveEndDate',
									@intTimeOrDays	= 1
	END
	



/*************************************************************************
		Remove all but products 8, 14, 16, 18 (and 142 - Pseudo BAFF Code for Flex Credit
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ProductBAFFCode] NOT IN ('8', '14', '142', '16', '18')


/*************************************************************************
		Include Product 142 when product 14 changes
*************************************************************************/
UPDATE DO
SET		[ActionFlag] = DO2.[ActionFlag]
FROM	DataOutFriedkinP01Payroll AS DO
		INNER JOIN DataOutFriedkinP01Payroll DO2	ON		DO2.[mapJobsID]		=	DO.[mapJobsID]
													AND		DO2.[PersonsID]		=	DO.[PersonsID]
													AND		DO2.[ProductBAFFCode]	=	'14'
													AND		DO.	[ProductBAFFCode]	=	'142'
													AND		DO2.[ActionFlag]		IS NULL
													AND		DO.[ActionFlag]			IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID

		
/*************************************************************************
		Include Product 14 when product 142 changes
*************************************************************************/
UPDATE DO
SET		[ActionFlag] = DO2.[ActionFlag]
FROM	DataOutFriedkinP01Payroll AS DO
		INNER JOIN DataOutFriedkinP01Payroll DO2	ON		DO2.[mapJobsID]		=	DO.[mapJobsID]
													AND		DO2.[PersonsID]		=	DO.[PersonsID]
													AND		DO2.[ProductBAFFCode]	=	'142'
													AND		DO.	[ProductBAFFCode]	=	'14'
													AND		DO2.[ActionFlag]		IS NULL
													AND		DO.[ActionFlag]			IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID





/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory			= 1,
							@intLogErrorsToArchive 	= 1
							

							
-- Updates to displayed data after archives so comparisons will match.							
UPDATE	DO142
SET		[EffectiveEndDate] = DO14.[EffectiveEndDate]
FROM	DataOutFriedkinP01Payroll AS DO142
		INNER JOIN DataOutFriedkinP01Payroll AS DO14	ON	DO14.[mapJobsID]		=	DO142.[mapJobsID]
														AND	DO14.[MapperID]			=	DO142.[MapperID]
														AND	DO14.[ErrorFlag] 		IS NULL
														AND	DO14.[ActionFlag] 		= 	'T'
														AND	DO14.[ProductBAFFCode]	=	'14'
WHERE	DO142.[mapJobsID] = @intJobsID
AND		DO142.[ErrorFlag] IS NULL
AND		DO142.[ActionFlag] = 'T'
AND		DO142.[ProductBAFFCode] = '142'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END

UPDATE	DO
SET		[EffectiveEndDate] = LEFT([EffectiveEndDate], 11)
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		Clear EffectiveEndDate for FlexCredits
*************************************************************************/
UPDATE	DO
SET		[EffectiveEndDate] = NULL
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ElementName] = 'FLEX CREDIT'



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
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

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
SET 	CompletedDateTime = GETDATE(), 
		LoadSuccess = 1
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

