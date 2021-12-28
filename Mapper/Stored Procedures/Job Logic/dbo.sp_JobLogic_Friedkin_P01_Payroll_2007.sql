create procedure stage.sp_JobLogic_Friedkin_P01_Payroll_2007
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Campus** to **Friedkin**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				10/24/2006

History:	Gopala				01/18/2008	Modified TD #2818
								Added logic to use Current Run Date for Terms added back.
								
			Eric Vaughn			04/14/2008	(TD #2938)
								Changed logic used to determine EffectiveStartDate and EffectiveEndDate
			
			Gopala				04/24/2008	(TD #2938)
								Corrected formatting logic due to Change Analysis mismatch issue.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 943
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Friedkin_P01_Payroll_2007]	@intEmployersID, 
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
	SET		@intJobsID 			= 943
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Friedkin_P01_Payroll_2007'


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
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Update value 1 - Pay Period'

UPDATE	DO
SET		[Value1] = PC.[PayPeriodCostPost]
FROM	DataOutFriedkinP01Payroll2007 AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	DO.mapJobsID = PC.mapJobsID
											AND	DO.mapEmployersID = PC.EmployersID
											AND DO.PersonsID = PC.PersonsID
		INNER JOIN camProducts AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		AND	PROD.[EmployerKey]  		= 	DO.[ProductBAFFCOde]
WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[ProductBAFFCode] in ('57','97','23','93','26','96')
ANd		DO.[ErrorFlag] IS NULL

/*************************************************************************
		Value2
*************************************************************************/
SET @varLogMsg = 'Update value 1'

UPDATE	DO
SET		[Value2] = 
			CASE 
				WHEN [ProductBAFFCode] = '8' AND [CampuseeCoverageLevelsID] = '1' THEN 'Employee Only'
				WHEN [ProductBAFFCode] = '8' AND [CampuseeCoverageLevelsID] = '8' THEN 'Employee and Family'
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID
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
				WHEN [ProductBAFFCode] = '18' AND [OptionBAFFCode] = '1' 	THEN '$2,000'
				WHEN [ProductBAFFCode] = '18' AND [OptionBAFFCode] = '2' 	THEN '$5,000'
				WHEN [ProductBAFFCode] = '18' AND [OptionBAFFCode] = '3' 	THEN '$10,000'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '1' 	THEN '50,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '2' 	THEN '100,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '3' 	THEN '200,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '4' 	THEN '300,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '5' 	THEN '400,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '6' 	THEN '500,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '15' 	THEN '400,000 Coverage Level'
				WHEN [ProductBAFFCode] = '8' AND [OptionBAFFCode] = '16' 	THEN '500,000 Coverage Level'
				ELSE NULL
			END
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID
ANd		[ErrorFlag] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Value7
*************************************************************************/
SET @varLogMsg = 'Update value 7'

UPDATE	DO
SET		[Value7] = EL.EmployerKey
FROM	DataOutFriedkinP01Payroll2007 AS DO
		INNER JOIN PersonsCampus CP	ON DO.mapJobsID = CP.mapJobsID
									AND DO.MapperID = CP.MapperID
		INNER JOIN camEmployersLocation EL	ON DO.mapEmployersID = EL.EmployersID
									AND CP.EmployersLocationID = EL.EmployersLocationID
WHERE	DO.[mapJobsID] = @intJobsID
ANd		DO.[ErrorFlag] IS NULL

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
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID

--TD #2938 
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll2007', 'RunDate',			113
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll2007', 'EffectiveStartDate',	113
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll2007', 'EffectiveEndDate',	113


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
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EffectiveStartDate] = REPLACE(LEFT([EffectiveStartDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EffectiveEndDate] = REPLACE(LEFT([EffectiveEndDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll2007 AS DO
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
FROM	DataOutFriedkinP01Payroll2007 DO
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
from DataOutFriedkinP01Payroll2007 DO
inner join DataOutFriedkinP01Payroll2007 DO2 ON DO2.[mapJobsID] = DO.[mapJobsID]
					 and DO2.[PersonsID] = DO.[PersonsID]
					 AND DO2.[ProductBAFFCode] = DO.[ProductBAFFCode]
					 AND DO2.[ProductBAFFCode] IN ('8', '14', '16', '18', '23', '26', '57', '93', '96', '97')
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
													AND	A.[ProductBAFFCode]		IN	(''8'', ''14'', ''16'', ''18'', ''23'', ''26'', ''57'', ''93'', ''96'', ''97'')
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
									@varTableName			= 'DataOutFriedkinP01Payroll2007',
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
									@varTableName			= 'DataOutFriedkinP01Payroll2007',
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
									@varTableName			= 'DataOutFriedkinP01Payroll2007',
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
									@varTableName			= 'DataOutFriedkinP01Payroll2007',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113


		/**********************************************************************************************	
				Update Rundate = current date for terms added back. TD #2818
		**********************************************************************************************/
		DECLARE	@varRunDate			varchar(25)
	
		SET @varRunDate	= (SELECT TOP 1 RunDate
		FROM	DataOutFriedkinP01Payroll2007 AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND	DO.[ErrorFlag] IS NULL
		AND	DO.[ActionFlag] <> 'T')

		UPDATE	DO
		SET	[RunDate] = ISNULL(@varRunDate,RunDate)
		FROM	DataOutFriedkinP01Payroll2007 AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND	DO.[ErrorFlag] IS NULL
		AND	DO.[ActionFlag] = 'T'		
		
		/**********************************************************************************************	
				Reformat Date before comparison to send terms once
		**********************************************************************************************/
		UPDATE	DO
		SET		[RunDate] = REPLACE(LEFT([RunDate], 11), ' ', '-')
		FROM	DataOutFriedkinP01Payroll2007 AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'		
		
		UPDATE	DO
		SET		[EffectiveStartDate] = REPLACE(LEFT([EffectiveStartDate], 11), ' ', '-')
		FROM	DataOutFriedkinP01Payroll2007 AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		
		UPDATE	DO
		SET		[EffectiveEndDate] = REPLACE(LEFT([EffectiveEndDate], 11), ' ', '-')
		FROM	DataOutFriedkinP01Payroll2007 AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		
		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutFriedkinP01Payroll2007',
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
		Remove all but products '8', '14', '16', '18', '23', '26', '57', '93', '96', '97'
*************************************************************************/
SET @varLogMsg = 'Remove products'

UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ProductBAFFCode] NOT IN ('8', '14', '16', '18', '23', '26', '57', '93', '96', '97')

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/**********************************************************************************************	
		TD #2938: Set dates based on new/changed deduction for products 57,97,23,93,26,98
**********************************************************************************************/
SET @varLogMsg = 'Set EffectiveStartDate for new products'

UPDATE	DO
SET		[EffectiveStartDate] = [CoverageBeginDate]
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'N'
AND		DO.[ProductBAFFCode] IN ('57','97','23','93','26','96')
AND		DO.[OptionBAFFCode] != 99

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/**********************************************************************************************	
		TD #2938: Set dates based on changed deduction amounts for products 57,97,23,93,26,98
**********************************************************************************************/
SET @varLogMsg = 'Set EffectiveStartDate for changed deduction amount'

UPDATE	DO
SET		DO.[EffectiveStartDate] = dbo.mapMaxDate(
												CAST(DO.[CoverageBeginDate] 	AS datetime), 
												CAST(DO.[CoverageCostChangeDate] 	AS datetime)
											)
FROM		DataOutFriedkinP01Payroll2007 AS DO
INNER JOIN	ArchiveDataOutFriedkinP01Payroll2007 AS ADO	
			ON 	ADO.[mapJobsID]			=		DO.[mapJobsID]
			AND	ADO.[PersonsID]			=		DO.[PersonsID]
			AND	ADO.[ProductBAFFCode]	=		DO.[ProductBAFFCode]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] IN ('57','97','23','93','26','96')
AND		DO.[Value1] != ADO.[Value1]
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/**********************************************************************************************	
		TD #2938: Set dates based on stopped deductions for products 57,97,23,93,26,98
**********************************************************************************************/
SET @varLogMsg = 'Set EffectiveEndDate for termed products'

UPDATE	DO
SET		[EffectiveEndDate] = CAST(ISNULL(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate]))		AS datetime)
FROM		DataOutFriedkinP01Payroll2007 AS DO
INNER JOIN	ArchiveDataOutFriedkinP01Payroll2007 AS ADO	
			ON 	ADO.[mapJobsID]			=		DO.[mapJobsID]
			AND	ADO.[PersonsID]			=		DO.[PersonsID]
			AND	ADO.[ProductBAFFCode]	=		DO.[ProductBAFFCode]
INNER JOIN PersonCoverage50 PC
			ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
INNER JOIN camProducts PROD
			ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] IN ('57','97','23','93','26','96')
AND		DO.[ActionFlag] = 'T'
AND		ADO.[ActionFlag] != 'T'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/**********************************************************************************************	
		TD #2938: Format dates correctly
**********************************************************************************************/
SET @varLogMsg = 'Format dates as dd-mon-yyyy'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll2007', 'RunDate',			113
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll2007', 'EffectiveStartDate',	113
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinP01Payroll2007', 'EffectiveEndDate',	113


UPDATE	DO
SET		[RunDate] = REPLACE(LEFT([RunDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EffectiveStartDate] = REPLACE(LEFT([EffectiveStartDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EffectiveEndDate] = REPLACE(LEFT([EffectiveEndDate], 11), ' ', '-')
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID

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
							

							
UPDATE	DO
SET		[EffectiveEndDate] = LEFT([EffectiveEndDate], 11)
FROM	DataOutFriedkinP01Payroll2007 AS DO
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
