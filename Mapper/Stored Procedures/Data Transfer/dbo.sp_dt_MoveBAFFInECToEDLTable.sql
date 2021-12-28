CREATE PROCEDURE stage.sp_dt_MoveBAFFInECToEDLTable
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*********************************
Purge the EDL Table
*********************************/

--TRUNCATE TABLE DataInBAFFEmployeeCoverageEDL


/***********************************
Copy the REcords from BAFFIn to The EDL Table
***********************************/
/*
INSERT	INTO DataInBAFFEmployeeCoverageEDL(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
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
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],                                                     -- [RecordID]
	[PersonsID],                                                    -- [PersonsID]
	[PersonsMapperID],                                              -- [PersonsMapperID]
	[DependentsMapperID],                                           -- [DependentsMapperID]
	[MapperID],                                                     -- [MapperID]
	[RecordType],                                                   -- [RecordType]
	[SSN],                                                          -- [SSN]
	[ProductsID],                                                   -- [ProductsID]
	[OptionsID],                                                    -- [OptionsID]
	[HasCOB],                                                       -- [HasCOB]
	[CoverageLevelsID],                                             -- [CoverageLevelsID]
	[CoverageBeginDate],                                            -- [CoverageBeginDate]
	[CoverageChangeDate],                                           -- [CoverageChangeDate]
	[CoverageEndDate],                                              -- [CoverageEndDate]
	[COBRABegin],                                                   -- [COBRABegin]
	[COBRAEnd],                                                     -- [COBRAEnd]
	[COBRAPaidThru],                                                -- [COBRAPaidThru]
	[EventDate],                                                    -- [EventDate]
	[PCPName1],                                                     -- [PCPName1]
	[PCPName2],                                                     -- [PCPName2]
	[PayPeriodCost],  -- [PayPeriodCost]
	[GoalAmount],                                                   -- [GoalAmount]
	[MonthlyCost],                                                  -- [MonthlyCost]
	[MonthlyPremium],                                               -- [MonthlyPremium]
	[Volume],                                                       -- [Volume]
	[EmployerKey],                                                  -- [EmployerKey]
	[ElectionTypeName],                                             -- [ElectionTypeName]
	[EventName],                                                    -- [EventName]
	[CoverageCOBRAFlag],                                            -- [CoverageCOBRAFlag]
	[DataChangeDate],                                               -- [DataChangeDate]
	[ProductStartDate],                                             -- [ProductStartDate]
	[CarrierStartDate],                                             -- [CarrierStartDate]
	[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
	[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
	[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
	[PayPeriodCostPosttax],                                         -- [PayPeriodCostPosttax]
	[MonthlyCostPosttax],                                           -- [MonthlyCostPosttax]
	[TaxFlag],                                                      -- [TaxFlag]
	[ConfirmationFlag],                                             -- [ConfirmationFlag]
	[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
	[PseudoSSN],                                                    -- [PseudoSSN]
	[EmployeeGUID],                                                 -- [EmployeeGUID]
	[EstPCP1Patient],                                               -- [EstPCP1Patient]
	[EstPCP2Patient],                                               -- [EstPCP2Patient]
	[AssignmentDate],                                               -- [AssignmentDate]
	[BillingCode],                                                  -- [BillingCode]
	[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
	[OptionComponent1],                                             -- [OptionComponent1]
	[OptionComponent2],                                             -- [OptionComponent2]
	[OptionComponent3],                                             -- [OptionComponent3]
	[OptionComponent4],                                             -- [OptionComponent4]
	[OptionComponent5],                                             -- [OptionComponent5]
	[OptionComponent6],                                             -- [OptionComponent6]
	[OptionComponent7],                                             -- [OptionComponent7]
	[OptionComponent8],                                             -- [OptionComponent8]
	[OptionComponent9],                                             -- [OptionComponent9]
	[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
	[ErrorFlag],                                                           -- [ErrorFlag]
	[ActionFlag]                                                            -- [ActionFlag]
	FROM 	BAFFInEmployeeCoverage
	)
*/


/***************************************
Update some of the Values in the Table
***************************************/
/*
UPDATE	DO
SET		MonthlyCost 		= CAST(MonthlyCost as decimal(18,2)),
		MonthlyPremium 		= CAST(MonthlyPremium as decimal(18,2)),
		Volume 				= CAST(Volume as decimal(18,2)),
		MonthlyCostPostTax 	= CAST(MonthlyCostPostTax as decimal(18,2))
FROM	DataInBAFFEmployeeCoverageEDL DO
WHERE	(ISNUMERIC(MonthlyCost) = 1			OR MonthlyCost IS NULL)
AND		(ISNUMERIC(MonthlyPremium) = 1		OR MonthlyPremium IS NULL)
AND		(ISNUMERIC(Volume) = 1				OR Volume IS NULL)
AND		(ISNUMERIC(MonthlyCostPostTax) = 1	OR MonthlyCostPostTax IS NULL)
*/

UPDATE	DO
SET		MonthlyCost 		= CAST(MonthlyCost as decimal(18,2)),
		MonthlyPremium 		= CAST(MonthlyPremium as decimal(18,2)),
		Volume 				= CAST(Volume as decimal(18,2)),
		MonthlyCostPostTax 	= CAST(MonthlyCostPostTax as decimal(18,2))
FROM	BAFFiNEmployeeCoverage DO
WHERE	(ISNUMERIC(MonthlyCost) = 1			OR MonthlyCost IS NULL)
AND		(ISNUMERIC(MonthlyPremium) = 1		OR MonthlyPremium IS NULL)
AND		(ISNUMERIC(Volume) = 1				OR Volume IS NULL)
AND		(ISNUMERIC(MonthlyCostPostTax) = 1	OR MonthlyCostPostTax IS NULL)


/*******************************
Clear the BAFFInEC and ArchiveBAFFInEC
*******************************/
--TRUNCATE TABLE ArchiveBAFFInEmployeeCoverage

--TRUNCATE TABLE BAFFInEmployeeCoverage


/***************************************
Move the SSN's to the BAFFInEmployee TAble
***************************************/
TRUNCATE TABLE BAFFInEmployees

INSERT	INTO BAFFInEmployees(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[SSN],
	[FirstName],
	[EmployersLocationName]
	)
	(
	SELECT DISTINCT
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	'EM',                                                   -- [RecordType]
	[SSN],                                                          -- [SSN]
	[PCPName1],
	[PCPName2]
	FROM 	BAFFInEmployeeCoverage
	)

TRUNCATE TABLE ArchiveBAFFInEmployees

INSERT INTO ArchiveBAFFInEmployees
SELECT	*
FROM	BAFFInEmployees
WHERE	mapJobsID = @intJobsID

/*************************
Clear the PCP Names from the EC Record
*************************/
UPDATE	EC
SET		PCPName1 = NULL,
		PCPName2 = NULL
FROM	BAFFInEmployeeCoverage EC


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
