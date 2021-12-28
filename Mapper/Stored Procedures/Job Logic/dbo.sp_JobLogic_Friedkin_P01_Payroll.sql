CREATE PROCEDURE stage.sp_JobLogic_Friedkin_P01_Payroll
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				06/26/2006

History:	Richard W Collins	07/24/2006	Modified	TD #922 (BAEDI) 
			Removed call to ZeroPad
			
			Gopala				10/06/2006  Modified	TD #1708
			Added logic for options 15, 16 (Vol AD&D Grandfathered)

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 807
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Friedkin_P01_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 807
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Friedkin_P01_Payroll'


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
		Add Flex Credit record for product 14
*************************************************************************/
/************************************************************
		Insert the  Data into  -- DataOutFriedkinP01Payroll --
************************************************************/
SET @varLogMsg = 'Insert Data into table'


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
		[Value4],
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
				DOP.[PersonsID],                                                    -- [PersonsID]
				DOP.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				DOP.[IsSubscriber],                                                 -- [IsSubscriber]
				DOP.[PersonsMapperID],                                              -- [PersonsMapperID]
				DOP.[DependentsMapperID],                                           -- [DependentsMapperID]
				DOP.[MapperID],                                                     -- [MapperID]
				DOP.[EmployeeSSN],                                                  -- [EmployeeSSN]
				DOP.[EmployeeFullName],                                             -- [EmployeeFullName]
				DOP.[RunDate],                                                      -- [RunDate]
				DOP.[EffectiveStartDate],                                           -- [EffectiveStartDate]
				DOP.[EffectiveEndDate],                                             -- [EffectiveEndDate]
				'142',                                                  		-- [ElementName]
				DOP.[Value1],                                                       -- [Value1]
				DOP.[Value2],                                                       -- [Value2]
				DOP.[Value3],                                                       -- [Value3]
				DOP.[Value4],														-- [Value4]
				'142',                                              				-- [ProductBAFFCode]
				DOP.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				DOP.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				DOP.[AdditionalInformation],                                        -- [AdditionalInformation]
				DOP.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				DOP.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				DOP.[CampusProductsID],                                             -- [CampusProductsID]
				DOP.[CampusOptionsID],                                              -- [CampusOptionsID]
				DOP.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				DOP.[ProcessOrder],                                                 -- [ProcessOrder]
				DOP.[IncludeInFile],                                                -- [IncludeInFile]
				DOP.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutFriedkinP01Payroll DOP 
			INNER JOIN Persons50 AS P
				ON P.[PersonsID] = DOP.[PersonsID]
--			INNER JOIN camEmployersLocation AS EL	
--				ON 	EL.[EmployersID] 		= 	@intEmployersID
--				AND	EL.[EmployersLocationID] 	= 	DOP.[Value4]
		WHERE	DOP.[mapJobsID] = @intJobsID
		AND		[ProductBAFFCode] = '14'
		AND		[ErrorFlag] IS NULL
		)

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Value1
*************************************************************************/
SET @varLogMsg = 'Update value 1'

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

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Value2
*************************************************************************/
SET @varLogMsg = 'Update value 1'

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

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Update Value2 for Flex Credit to Pending, if not Approved if a record
		exists in the Pending Table for Product 14
*************************************************************************/
SET @varLogMsg = 'Update flex credit'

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



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Value3
*************************************************************************/
SET @varLogMsg = 'Update value 3'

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
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '15' THEN '400,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '16' THEN '500,000 Coverage Level'
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business rule'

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


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Only need dd-mon-yyyy
SET @varLogMsg = 'Get dd-mm-yyyy'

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

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Error Out all old Pending records if there are more than 1
*************************************************************************/
SET @varLogMsg = 'Error pending records'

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

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
SET @varLogMsg = 'Update terminations'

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
				Reformat Date before comparison to send terms once
		**********************************************************************************************/
		UPDATE	DO
		SET		[RunDate] = REPLACE(LEFT([RunDate], 11), ' ', '-')
		FROM	DataOutFriedkinP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'		
		
		UPDATE	DO
		SET		[EffectiveStartDate] = REPLACE(LEFT([EffectiveStartDate], 11), ' ', '-')
		FROM	DataOutFriedkinP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		
		UPDATE	DO
		SET		[EffectiveEndDate] = REPLACE(LEFT([EffectiveEndDate], 11), ' ', '-')
		FROM	DataOutFriedkinP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		
		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutFriedkinP01Payroll',
									@vcColumnName	= 'EffectiveEndDate',
									@intTimeOrDays	= 1
	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Remove all but products 8, 14, 16, 18 (and 142 - Pseudo BAFF Code for Flex Credit
*************************************************************************/
SET @varLogMsg = 'Remove products'

UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutFriedkinP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ProductBAFFCode] NOT IN ('8', '14', '142', '16', '18')

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Include Product 142 when product 14 changes
*************************************************************************/
SET @varLogMsg = 'Insert products'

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

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
/*************************************************************************
		Include Product 14 when product 142 changes
*************************************************************************/
SET @varLogMsg = 'Include products'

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



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

	


/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
SET @varLogMsg = 'Log changes'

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

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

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
