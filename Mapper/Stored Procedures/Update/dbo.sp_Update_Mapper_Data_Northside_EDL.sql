CREATE PROCEDURE stage.sp_Update_Mapper_Data_Northside_EDL
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		10/28/2002

History:	Hung Bui		10/28/2002		Created
											1. EC record: If the employee is active in Campus but is not included in the file then
											set option id of product 26 and 24 to '2'
											2. CoverageCostChangeDate: If the Bill Premium has changed then File Date
											3. Tax Flag: If Product ID 56 has Option ID = 1 then '1'
											If Product ID 56 has Option ID = 2 then '0'

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Northside_EDL 24, 410
*******************************************************************/

SET NOCOUNT ON

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @intErrNo				int
DECLARE @intError				int

DECLARE @cCF					char(1)

DECLARE @vcMsg					varchar(255)
DECLARE @vcSql					varchar(3000)

DECLARE @varSPMapperData	varchar(255)

SET @cCF = 'S'		-- S for Synchronization with Campus


/*							
DECLARE	@intEmployersID 		int,
		@intJobsID 			int,
		@intFileLoadLogID		int,
		@varLSPrefix			varchar(500),
		@intNextYearMode		int,
		@intCampusEmployersID	int

SELECT	@intEmployersID 		= 24,
		@intJobsID 			= 410,
		@intFileLoadLogID 		= -1,
		@varLSPrefix 			= '[10.25.146.10].[V50_Campus].[dbo].',
		@intNextYearMode 		= 0,
		@intCampusEmployersID 	= 4
*/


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
		SET		@intErrNo = 2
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
		SET		@intErrNo = 3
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
		SET		@intErrNo = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables		@intEmployersID, 
										@intJobsID,
										@varLSPrefix,
										@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 6
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


/******************************************************************
2. CoverageCostChangeDate: If the Bill Premium has changed then File Date
*******************************************************************/
UPDATE	EC
SET		[CoverageCostChangeDate] = GETDATE()
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN PersonsCampus AS P
			ON 	P.[SSN] = EC.[SSN]
		INNER JOIN PersonCoverageCampus AS PC
			ON 	PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
			AND PROD.[EmployerKey] = EC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] = PC.[ProductsID]
			AND	OPT.[OptionsID] = PC.[OptionsID]
			AND	OPT.[EmployerKey] = EC.[OptionsID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		(
			CAST(EC.[PayPeriodCost] AS decimal(18, 2))			!= PC.[PayPeriodCostPre] OR
			CAST(EC.[PayPeriodCostPostTax] AS decimal(18, 2))	!= PC.[PayPeriodCostPost] OR
			CAST(EC.[MonthlyCost] AS decimal(18, 2))			!= PC.[MonthlyCostPre] OR
			CAST(EC.[MonthlyCostPostTax] AS decimal(18, 2)) 	!= PC.[MonthlyCostPost] 
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
3. Tax Flag: If Product ID 56 has Option ID = 1 then '1' (Pre Tax)
If Product ID 56 has Option ID = 2 then '0' (Post Tax)
*******************************************************************/
UPDATE	EC
SET		[TaxFlag] = 
			CASE (
					SELECT	OPT.[EmployerKey]
							FROM PersonsCampus AS P
							INNER JOIN PersonCoverageCampus AS PC
								ON PC.[PersonsID] = P.[PersonsID]
							INNER JOIN camProducts AS PROD
								ON PROD.[ProductsID] = PC.[ProductsID]
							INNER JOIN camOptions AS OPT
								ON OPT.[OptionsID] = PC.[OptionsID]
					WHERE	P.[SSN] = EC.[SSN]
					AND		PROD.[EmployerKey] = '56'
				)
				WHEN '1' THEN 1
				WHEN '2' THEN 0
				ELSE [TaxFlag]
			END
FROM	BAFFInEmployeeCoverage AS EC
WHERE	EC.[mapJobsID] = 410

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
Set PayPeriodCost (Pre/Post), MonthlyCost (Pre/Post) according to 
Option ID of Product 56
*******************************************************************/
UPDATE	EC
SET		[PayPeriodCostPostTax] = '0.00',
		[MonthlyCostPostTax] = '0.00'
FROM	BAFFInEmployeeCoverage AS EC
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[TaxFlag] = '1'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


UPDATE	EC
SET		[PayPeriodCost] = '0.00',
		[MonthlyCost] = '0.00'
FROM	BAFFInEmployeeCoverage AS EC
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[TaxFlag] = '0'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/************************************************************
1. EC record: If the employee is active in Campus but is not included in the file then
set option id of product 26 and 24 to '2'
Insert Data into  -- PersonCoverage50 --
************************************************************/
-- Add coverage record for ProductsID 24
/*
INSERT	INTO BAFFINEmployeeCoverage(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABegin],
		[COBRAEnd],
		[COBRAPaidThru],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCOBRAFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[OptionComponent1],
		[OptionComponent2],
		[OptionComponent3],
		[OptionComponent4],
		[OptionComponent5],
		[OptionComponent6],
		[OptionComponent7],
		[OptionComponent8],
		[OptionComponent9],
		[TerminationAssignmentDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
			@intEmployersID,                                               	-- [mapEmployersID]
			@intJobsID,                                                    	-- [mapJobsID]
			@intLogLoadID,                                             		-- [mapFileLoadLogID]
			--RecordID,                                                     -- [RecordID]
			P.[PersonsID],                                                  -- [PersonsID]
			P.[MapperID],                                              		-- [PersonsMapperID]
			Null,                                           				-- [DependentsMapperID]
			P.[MapperID],                                                   -- [MapperID]
			'EC',                                                 			-- [RecordType]
			P.[SSN],                                                        -- [SSN]
			'24',                                                 			-- [ProductsID]
			'2',                                                  			-- [OptionsID]
			Null,                                                     		-- [HasCOB]
			'0',                                           					-- [CoverageLevelsID]
			'01/01/2003',                                          			-- [CoverageBeginDate]
			'01/01/2003',                                          			-- [CoverageChangeDate]
			Null,                                            				-- [CoverageEndDate]
			Null,                                            				-- [COBRABegin]
			Null,                                            				-- [COBRAEnd]
			Null,                                            				-- [COBRAPaidThru]
			GETDATE(),                                                  	-- [EventDate]
			Null,                                            				-- [PCPName1]
			Null,                                            				-- [PCPName2]
			'0.00',                                              			-- [PayPeriodCost]
			'0',                                                 			-- [GoalAmount]
			'0.00',                                              			-- [MonthlyCost]
			'0',                                             				-- [MonthlyPremium]
			'0',                                             				-- [Volume]
			Null,                                            				-- [EmployerKey]
			Null,                                            				-- [ElectionTypeName]
			Null,                                            				-- [EventName]
			Null,                                            				-- [CoverageCOBRAFlag]
			GETDATE(),                                             			-- [DataChangeDate]
			'01/01/2003',                                          			-- [ProductStartDate]
			'01/01/2003',                                          			-- [CarrierStartDate]
			Null,                                            				-- [CarrierTerminationDate]
			Null,                                            				-- [ProdOptCovTerminationDate]
			'01/01/2003',                                          			-- [CoverageCostChangeDate]
			'0.00',                                              			-- [PayPeriodCostPosttax]
			'0.00',                                              			-- [MonthlyCostPosttax]
			'0',                                                    		-- [TaxFlag]
			Null,                                            				-- [ConfirmationFlag]
			Null,                                            				-- [ConfirmationDateTime]
			Null,                                            				-- [PseudoSSN]
			Null,                                            				-- [EmployeeGUID]
			Null,                                            				-- [EstPCP1Patient]
			Null,                                            				-- [EstPCP2Patient]
			Null,                                            				-- [AssignmentDate]
			Null,                                            				-- [BillingCode]
			Null,                                            				-- [PriorMonthCoverage]
			Null,                                            				-- [OptionComponent1]
			Null,                                            				-- [OptionComponent2]
			Null,                                            				-- [OptionComponent3]
			Null,                                            				-- [OptionComponent4]
			Null,                                            				-- [OptionComponent5]
			Null,                                            				-- [OptionComponent6]
			Null,                                            				-- [OptionComponent7]
			Null,                                            				-- [OptionComponent8]
			Null,                                            				-- [OptionComponent9]
			Null,                                            				-- [TerminationAssignmentDate]
			NULL,                                                           -- [ErrorFlag]
			'I'                                                            	-- [ActionFlag]

		FROM 	PersonsCampus AS P 
				LEFT JOIN BAFFInEmployees AS E			ON 	E.[SSN] = P.[SSN]														
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] = 14									-- Active
		AND		E.[SSN] IS Null
	)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


-- Add coverage record for ProductsID 26
INSERT	INTO BAFFINEmployeeCoverage(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABegin],
		[COBRAEnd],
		[COBRAPaidThru],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCOBRAFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[OptionComponent1],
		[OptionComponent2],
		[OptionComponent3],
		[OptionComponent4],
		[OptionComponent5],
		[OptionComponent6],
		[OptionComponent7],
		[OptionComponent8],
		[OptionComponent9],
		[TerminationAssignmentDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
			@intEmployersID,                                               	-- [mapEmployersID]
			@intJobsID,                                                    	-- [mapJobsID]
			@intLogLoadID,                                             		-- [mapFileLoadLogID]
			--RecordID,                                                     -- [RecordID]
			P.[PersonsID],                                                  -- [PersonsID]
			P.[MapperID],                                              		-- [PersonsMapperID]
			Null,                                           				-- [DependentsMapperID]
			P.[MapperID],                                                   -- [MapperID]
			'EC',                                                 			-- [RecordType]
			P.[SSN],                                                        -- [SSN]
			'26',                                                 			-- [ProductsID]
			'2',                                                  			-- [OptionsID]
			Null,                                                     		-- [HasCOB]
			'0',                                           					-- [CoverageLevelsID]
			'01/01/2003',                                          			-- [CoverageBeginDate]
			'01/01/2003',                                          			-- [CoverageChangeDate]
			Null,                                            				-- [CoverageEndDate]
			Null,                                            				-- [COBRABegin]
			Null,                                            				-- [COBRAEnd]
			Null,                                            				-- [COBRAPaidThru]
			GETDATE(),                                                  	-- [EventDate]
			Null,                                            				-- [PCPName1]
			Null,                                            				-- [PCPName2]
			'0.00',                                              			-- [PayPeriodCost]
			'0',                                                 			-- [GoalAmount]
			'0.00',                                              			-- [MonthlyCost]
			'0',                                             				-- [MonthlyPremium]
			'0',                                             				-- [Volume]
			Null,                                            				-- [EmployerKey]
			Null,                                            				-- [ElectionTypeName]
			Null,                                            				-- [EventName]
			Null,                                            				-- [CoverageCOBRAFlag]
			GETDATE(),                                             			-- [DataChangeDate]
			'01/01/2003',                                          			-- [ProductStartDate]
			'01/01/2003',                                          			-- [CarrierStartDate]
			Null,                                            				-- [CarrierTerminationDate]
			Null,                                            				-- [ProdOptCovTerminationDate]
			'01/01/2003',                                          			-- [CoverageCostChangeDate]
			'0.00',                                              			-- [PayPeriodCostPosttax]
			'0.00',                                              			-- [MonthlyCostPosttax]
			'0',                                                    		-- [TaxFlag]
			Null,                                            				-- [ConfirmationFlag]
			Null,                                            				-- [ConfirmationDateTime]
			Null,                                            				-- [PseudoSSN]
			Null,                                            				-- [EmployeeGUID]
			Null,                                            				-- [EstPCP1Patient]
			Null,                                            				-- [EstPCP2Patient]
			Null,                                            				-- [AssignmentDate]
			Null,                                            				-- [BillingCode]
			Null,                                            				-- [PriorMonthCoverage]
			Null,                                            				-- [OptionComponent1]
			Null,                                            				-- [OptionComponent2]
			Null,                                            				-- [OptionComponent3]
			Null,                                            				-- [OptionComponent4]
			Null,                                            				-- [OptionComponent5]
			Null,                                            				-- [OptionComponent6]
			Null,                                            				-- [OptionComponent7]
			Null,                                            				-- [OptionComponent8]
			Null,                                            				-- [OptionComponent9]
			Null,                                            				-- [TerminationAssignmentDate]
			NULL,                                                           -- [ErrorFlag]
			'I'                                                            	-- [ActionFlag]

		FROM 	PersonsCampus AS P 
				LEFT JOIN BAFFInEmployees AS E			ON 	E.[SSN] = P.[SSN]														
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] = 14									-- Active
		AND		E.[SSN] IS Null
	)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


-- Set TaxFlag value for ProductsID 24
UPDATE	EC
SET		[TaxFlag] =
			CASE
				WHEN OPT.[EmployerKey] = 1 THEN '1'
				ELSE EC.[TaxFlag]
			END
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN PersonsCampus AS P	ON 	P.[SSN] = EC.[SSN]
		INNER JOIN PersonCoverageCampus AS PC	ON	PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD	ON 	PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT	ON 	OPT.[ProductsID] = PC.[ProductsID]
										AND	OPT.[OptionsID] = PC.[OptionsID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '24'
AND		EC.[ActionFlag] = 'I'
AND		PROD.[EmployerKey] = '56'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


-- Set TaxFlag value for ProductsID 26
UPDATE	EC
SET		[TaxFlag] =
			CASE
				WHEN OPT.[EmployerKey] = 1 THEN '1'
				ELSE EC.[TaxFlag]
			END
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN PersonsCampus AS P	ON 	P.[SSN] = EC.[SSN]
		INNER JOIN PersonCoverageCampus AS PC	ON	PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD	ON 	PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT	ON 	OPT.[ProductsID] = PC.[ProductsID]
										AND	OPT.[OptionsID] = PC.[OptionsID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '26'
AND		EC.[ActionFlag] = 'I'
AND		PROD.[EmployerKey] = '56'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Update CoverageCostChangeDate.'
			WHEN 2 THEN 'Error There was a Problem Update TaxFlag.'
			WHEN 3 THEN 'Error There was a Problem Inserting EC record for Product 24.'
			WHEN 4 THEN 'Error There was a Problem Inserting EC record for Product 26.'
			WHEN 5 THEN 'Error There was a Problem Updating TaxFlag for Product 24.'
			WHEN 6 THEN 'Error There was a Problem Updating TaxFlag for Product 26.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
