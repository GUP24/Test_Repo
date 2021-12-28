create procedure stage.sp_DATAOUT_BorderFoods_P01P02P03
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC05UnumLifeSubscriber table

Inputs  :   EmployersID	@intEmployersID 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Hung Bui	Created		12/03/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varLocation1	varchar(255)
DECLARE @varLocation2	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 29
	SET @intJobsID 				= 319
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Delete the DataOutICWC05UnumLifeSubscriber Table
DELETE
FROM	DataOutBorderFoodsP01P02P03Payroll
WHERE	mapJobsID = @intJobsID


--Get the Location
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Location1', @varLocation1 OUTPUT
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Location2', @varLocation2 OUTPUT

IF 	@varLocation1 IS NULL
	SET	@varLocation1 = ''

IF	@varLocation2 IS NULL
	SET	@varLocation2 = ''

/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutBorderFoodsP01P02P03Payroll(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[EmployeeID],
	[BenefitCode],
	[BenefitStatus],
	[BenefitBeginDate],
	[BenefitEndDate],
	[Smoker],
	[EmployeeAmount],
	[SpouseAmount],
	[ChildrenAmount],
	[SpouseLastName],
	[SpouseFirstName],
	[SpouseDOB],
	[YoungestChildLastName],
	[YoungestChildFirstName],
	[YoungestChildDOB],
	[PreTaxContribution],
	[DeductionTier],
	[ProductsID],
	[ProductEmployerKey],
	[OptionsID],
	[OptionEmployerKey],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[ClassEmployerKey],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT
			@intEmployersID,                                               -- [mapEmployersID]
			@intJobsID,                                                    -- [mapJobsID]
			@intFileLoadLogID,                                             -- [mapFileLoadLogID]
			--[RecordID],                                                     -- [RecordID]
			P.[PersonsID],                                                    -- [PersonsID]
			P.[MapperID],                                              -- [PersonsMapperID]
			NULL,                                           -- [DependentsMapperID]
			P.[MapperID],                                                     -- [MapperID]
			PROD.EmployerKey,                                                   -- [RecordType]
			P.SSN,                                                   -- [EmployeeID]
			PROD.EmployerKey,                                                  -- [BenefitCode]
			CLASS.EmployerKey,                                                -- [BenefitStatus]
			PC.CoverageBeginDate,                                             -- [BenefitBeginDate]
			PC.CoverageEndDate,                                               -- [BenefitEndDate]
			NULL,                                                       -- [Smoker]
			NULL,                                               -- [EmployeeAmount]
			NULL,                                                 -- [SpouseAmount]
			NULL,                                               -- [ChildrenAmount]
			NULL,                                               -- [SpouseLastName]
			NULL,                                              -- [SpouseFirstName]
			NULL,                            -- [SpouseDOB]
			NULL,                                        -- [YoungestChildLastName]
			NULL,                                       -- [YoungestChildFirstName]
			NULL,                                             -- [YoungestChildDOB]
			NULL,                                           -- [PreTaxContribution]
			NULL,                                                -- [DeductionTier]
			PC.[ProductsID],                                                   -- [ProductsID]
			PROD.EmployerKey,                                           -- [ProductEmployerKey]
			PC.[OptionsID],                                                    -- [OptionsID]
			OPT.EmployerKey,                                            -- [OptionEmployerKey]
			PC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
			PC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
			PC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
			PC.[CoverageEndDate],                                              -- [CoverageEndDate]
			CLASS.EmployerKey,                                             -- [ClassEmployerKey]
			NULL,                                                    -- [ErrorFlag]
			NULL                                                   -- [ActionFlag]

		FROM 	Persons45 AS P
				INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camClasses AS CLASS			ON P.eeClassID = CLASS.eeClassID
				INNER JOIN camEmployersLocation EL		ON P.EmployersLocationID = EL.EmployersLocationID
		WHERE 	P.mapJobsID = @intJobsID
		AND		PROD.EmployerKey IN ('1','13','14','16','17','18','19','20','49')
		AND		OPT.OptOutFlag = 0
		AND		(
					EL.EmployerKey = @varLocation1
				OR	EL.EmployerKey = @varLocation2
				)
	)			 
	
/*
--Insert a printable record for the OptLife
INSERT	INTO DataOutBorderFoodsP01P02P03Payroll(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[EmployeeID],
	[BenefitCode],
	[BenefitStatus],
	[BenefitBeginDate],
	[BenefitEndDate],
	[Smoker],
	[EmployeeAmount],
	[SpouseAmount],
	[ChildrenAmount],
	[SpouseLastName],
	[SpouseFirstName],
	[SpouseDOB],
	[YoungestChildLastName],
	[YoungestChildFirstName],
	[YoungestChildDOB],
	[PreTaxContribution],
	[DeductionTier],
	[ProductsID],
	[ProductEmployerKey],
	[OptionsID],
	[OptionEmployerKey],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[ClassEmployerKey],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT	DISTINCT
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			--[RecordID],
			[PersonsID],
			[PersonsMapperID],
			[DependentsMapperID],
			[MapperID],
			'14',
			[EmployeeID],
			'14',
			[BenefitStatus],
			NULL,
			NULL,
			[Smoker],
			[EmployeeAmount],
			[SpouseAmount],
			[ChildrenAmount],
			[SpouseLastName],
			[SpouseFirstName],
			[SpouseDOB],
			[YoungestChildLastName],
			[YoungestChildFirstName],
			[YoungestChildDOB],
			[PreTaxContribution],
			[DeductionTier],
			0,
			'0',
			0,
			'0',
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			99,
			[ActionFlag]

	FROM 	DataOutBorderFoodsP01P02P03Payroll
	WHERE 	mapJobsID = @intJobsID
	AND		ProductEmployerKey IN ('14','16','18')
	)			 
*/	
	
--Update the Employee Life Fields
UPDATE	DO
SET		[Smoker] 			= OPT.EmployerKey,
		[EmployeeAmount] 	= PC.Volume
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = DO.PersonsID
											AND PC.ProductsID = DO.ProductsID
		INNER JOIN camOptions AS OPT			ON OPT.ProductsID = DO.ProductsID
												AND OPT.OptionsID = DO.OptionsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
	
UPDATE	DO
SET		[EmployeeAmount] 	= PC.Volume
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = DO.PersonsID
											AND PC.ProductsID = DO.ProductsID
		INNER JOIN camOptions AS OPT			ON OPT.ProductsID = DO.ProductsID
												AND OPT.OptionsID = DO.OptionsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '13'

--Update the Spouse Life Fields
UPDATE	DO
SET		[SpouseAmount]	= PC.Volume
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = DO.PersonsID
											AND PC.ProductsID = DO.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '16'

--Update the Child Life Fields
UPDATE	DO
SET		[ChildrenAmount]	= PC.Volume
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = DO.PersonsID
											AND PC.ProductsID = DO.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '18'


--Update the 401K
UPDATE	DO
SET		[PreTaxContribution]	= PC.Volume
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = DO.PersonsID
											AND PC.ProductsID = DO.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '49'


--Update the FSA
UPDATE	DO
SET		[DeductionTier]	= CASE PC.[TaxFlag]	
									WHEN 0 THEN CONVERT(varchar, (PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
									WHEN 1 THEN CONVERT(varchar, (PC.[PayPeriodCostPre]))				-- [DeductionAmount] Pre  tax
									WHEN 2 THEN CONVERT(varchar, (PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
									ELSE CONVERT(varchar, (PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]))		-- [DeductionAmount] Both
								END
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN PersonCoverage45 AS PC		ON PC.PersonsID = DO.PersonsID
											AND PC.ProductsID = DO.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey IN ('19','20')


UPDATE	DO
SET		[SpouseLastName] = D.LastName,
		[SpouseFirstName] = D.FirstName,
		[SpouseDOB] = D.DateOfBirth
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN Dependents45 D ON DO.PersonsID = D.PersonsID
		INNER JOIN cameeDependentRelation DR ON D.eeDependentRelationID = DR.eeDependentRelationID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '16'
AND		D.IsBeneficiary IN (2,3)
AND		DR.RelationType IN (2,3)


/*********************
Get the Youngest Dep
**********************/
CREATE TABLE #tmpDOB
	(PersonsID int, DOB datetime)
	
CREATE TABLE #tmpMapperID
	(PersonsID int, MapperID uniqueidentifier)
	

INSERT INTO #tmpDOB
SELECT	PersonsID, MAX(DateOfBirth) AS DOB
FROM	Dependents45 D
		INNER JOIN cameeDependentRelation DR ON D.eeDependentRelationID = DR.eeDependentRelationID
WHERE	mapJobsID = @intJobsID
AND		IsBeneficiary IN (2,3)
AND		DR.RelationType IN (4,5)
GROUP BY PersonsID


INSERT INTO #tmpMapperID
SELECT	D.PersonsID, CAST(MIN(CAST(D.MapperID as varchar(50))) as uniqueidentifier)
FROM	#tmpDOB T
		INNER JOIN Dependents45 D ON T.PersonsID = D.PersonsID
								AND T.DOB = D.DateOfBirth
		INNER JOIN cameeDependentRelation DR ON D.eeDependentRelationID = DR.eeDependentRelationID
WHERE	mapJobsID = @intJobsID
AND		IsBeneficiary IN (2,3)
AND		DR.RelationType IN (4,5)
GROUP BY D.PersonsID


UPDATE	DO
SET		[YoungestChildLastName] = D.LastName,
		[YoungestChildFirstName] = D.FirstName,
		[YoungestChildDOB] = D.DateOfBirth
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN #tmpMapperID T ON DO.PersonsID = T.PersonsID
		INNER JOIN Dependents45 D ON T.MapperID = D.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '18'


DROP TABLE #tmpDOB
DROP TABLE #tmpMapperID




	
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
