CREATE PROCEDURE stage.sp_pb_pbBAFFEmpCoverageSelectCore
 @intEmployersID as Int ,
 @intJobsID as Int,
 @intFileLoadLogID as Int

AS  

/******************************************************************
Purpose :	This Proc will run insert into the DataOutpbBAFFEmployeeCoverage 
			table from the Plane.biz.
			

Inputs  :   EmployersID
			JobsID
			FileLoadLogID
		
Returns :   None

Authors	:	Gopala				10/30/2008

History:	Gopala				08/25/2009	TD #3547
			Added logic to insert non-core records into the BAFFIn table
			
Notes:		
******************************************************************/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 10004
	SET @intJobsID 				= 1188
	SET	@intFileLoadLogID		= -1
*/

  
DECLARE @varStoredProc			varchar(200)
DECLARE @varSPName 				varchar(200)
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)

SET @varStoredProc = 'sp_pb_pbBAFFEmpCoverageSelectCore'

SET NOCOUNT ON

/************************************************************************
	Create temp table and retrieve all new coverage records
************************************************************************/
CREATE TABLE #tmpEC (mapEmployersID int, EmployerID int, PeriodID int, BenefitID int, PersonID int, SSN varchar(11), CoverageBeginDate datetime, CoverageChangeDate datetime,
	PlanCode varchar(10), PreTaxPersonPayPeriodAmount money, AfterTaxPersonPayPeriodAmount money, AfterTaxPersonAnnualAmount money, 
	PreTaxPersonAnnualAmount money, DataChangeDate datetime, TaxBasisID int, benefitTypeID int, InternalExternal char(1), CoverageAmount money,
	PlanID int, TierID int, InsuredTypeID int, OptionID int, BenefitAmount money, TimesSalaryAmount money, Status char(1), 
	CoverageAmountID int, BenefitBAFFCode varchar(5), PlanBAFFCode varchar(5), TierBAFFCode varchar(5), BenefitGroupCode varchar(50),
	PlanGroupCode varchar(50),TierGroupCode varchar(50))

INSERT INTO #tmpEC
select   
	  @intEmployersID,
      SI.EmployerID,  
      SI.PeriodID,  
      SI.BenefitID,  
      P.PersonID,     
      P.SSN,  
      Cast(SI.CoverageBeginDate as datetime) AS CoverageBeginDate,  
      Cast(SI.CoverageChangeDate as datetime) AS CoverageChangeDate,  
      SI.PlanCode,  
--      ISNULL(SI.PreTaxPersonPayPeriodAmount, 0),
      CASE SI.BenefitTypeID
      		WHEN 23 THEN ISNULL(SICFSA.PayPeriodAmount, 0)
      		ELSE
      			ISNULL(SI.PreTaxPersonAnnualAmount, 0)
      		END,
      ISNULL(SI.AfterTaxPersonPayPeriodAmount, 0),
      ISNULL(SI.AfterTaxPersonAnnualAmount, 0), 
      CASE SI.BenefitTypeID
      		WHEN 23 THEN ISNULL(SICFSA.AnnualAmount, 0)
      		ELSE
      			ISNULL(SI.PreTaxPersonAnnualAmount, 0)
      		END,
      Cast(SI.DataChangeDate as datetime) AS DataChangeDate,  
      SI.TaxBasisID,  
      SI.benefitTypeID,  
      UBT.InternalExternal,  
      ISNULL(SICL.CoverageAmount,0),  
      SICM.PlanID,  
      SICM.TierID,  
      SICL.InsuredTypeID,  
      SICDB.OptionID,  
      ISNULL(SICDB.BenefitAmount,0),  
      ISNULL(SICL.TimesSalaryAmount,0),  
      SI.Status,
--      
	  CASE
	  WHEN
	    SICL.TimesSalaryAmount > 0 THEN SICL.TimesSalaryAmount
	  ELSE SICL.CoverageAmount
	  END, 		--CoverageAmountID
      Null, 	--BenefitBAFFCode,
      Null, 	--PlanBAFFCode,
      Null, 	--TierBAFCode,
      'BENEFIT',--BenefitGroupCode
      Null,		--PlanGroupCode
      Null 		--TierGroupCode
      
from pbSelectionItem SI  
  
join pbPerson P  
on P.EmployerID = SI.EmployerId  
 and P.PersonID = SI.PersonID  
  
join pbUPCBenefitType UBT  
on   SI.BenefitTypeId = UBT.BenefitTypeID  
  
left outer join pbSelectionItemCoreMultiLevelCoverage SICM  
  on  SI.EmployerID = SICM.EmployerID  
  and  SI.PeriodID = SICM.PeriodID  
  and  SI.BenefitID = SICM.BenefitID  
  and  SI.PersonID = SICM.PersonID  
  and  SI.DependentID = SICM.DependentID  
left outer join pbSelectionItemCoreDisability SICDB  
  on  SI.EmployerID = SICDB.EmployerID  
  and  SI.PeriodID = SICDB.PeriodID  
  and  SI.BenefitID = SICDB.BenefitID  
  and  SI.PersonID = SICDB.PersonID  
  and  SI.DependentID = SICDB.DependentID  
left outer join pbSelectionItemCoreLife SICL  
  on  SI.EmployerID = SICL.EmployerID  
  and  SI.PeriodID = SICL.PeriodID  
  and  SI.BenefitID = SICL.BenefitID  
  and  SI.PersonID = SICL.PersonID  
  and  SI.DependentID = SICL.DependentID  
left outer join pbSelectionItemCoreFSA SICFSA  
  on  SI.EmployerID = SICFSA.EmployerID  
  and  SI.PeriodID = SICFSA.PeriodID  
  and  SI.BenefitID = SICFSA.BenefitID  
  and  SI.PersonID = SICFSA.PersonID  
  and  SI.DependentID = SICFSA.DependentID  

where   
        SI.mapEmployersID = @intEmployersID  
        AND	SI.mapJobsID  = @intJobsID

and SI.DependentID = 0  
  
---------
/************************************************************************
	Create Plan record which will be used in CoreDataReturn table to 
	obtain BAFF Codes
************************************************************************/


-- BenefitTypeID 23 (Core - FSA)

UPDATE tmpEC
SET PlanGroupCode = 'PLAN'
FROM #tmpEC tmpEC
	INNER JOIN pbCoreFSAParameter cpp
			ON 	tmpEC.EmployerID = cpp.EmployerID
			AND tmpEC.PeriodID = cpp.PeriodID
			AND	tmpEC.BenefitID = cpp.BenefitID
			AND cpp.FSATypeID IN (0,1)
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitTypeID = 23

---------
-- BenefitTypeID 25 (Core - Multilevel Coverage)

UPDATE tmpEC
SET PlanGroupCode = 'PLAN:' + cast(cpp.PlanID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN pbCoreMultiLevelCoverageParameterPlan cpp
			ON 	tmpEC.EmployerID 	= cpp.EmployerID
			AND tmpEC.PeriodID 		= cpp.PeriodID
			AND	tmpEC.BenefitID 	= cpp.BenefitID
			AND tmpEC.PlanID 		= cpp.PlanID
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitTypeID = 25

UPDATE tmpEC
SET TierGroupCode = 'PLAN:' + cast(cppt.PlanID as varchar) + '-TIER:' + cast(cppt.TierID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN pbCoreMultiLevelCoverageParameterPlanTier cppt
			ON 	tmpEC.EmployerID 	= cppt.EmployerID
			AND tmpEC.PeriodID 		= cppt.PeriodID
			AND	tmpEC.BenefitID 	= cppt.BenefitID
			AND tmpEC.PlanID 		= cppt.PlanID
			AND tmpEC.TierID 		= cppt.TierID
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitTypeID = 25


---------
-- BenefitTypeID 26, 27, 28 (Core - Basic, Supplemental)

UPDATE tmpEC
SET PlanGroupCode = 'INSURED:' + cast(cpp.InsuredTypeID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN pbCoreLifeParameterInsured cpp
			ON 	tmpEC.EmployerID = cpp.EmployerID
			AND tmpEC.PeriodID = cpp.PeriodID
			AND	tmpEC.BenefitID = cpp.BenefitID
			AND tmpEC.InsuredTypeID = cpp.InsuredTypeID
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitTypeID in (26,27,28)

UPDATE tmpEC
SET TierGroupCode = 'INSURED:' + cast(cppt.InsuredTypeID as varchar) + '-COVERAGEAMOUNT:' + cast(cppt.CoverageAmountID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN pbCoreLifeParameterInsuredCoverageAmounts cppt
			ON 	tmpEC.EmployerID = cppt.EmployerID
			AND tmpEC.PeriodID = cppt.PeriodID
			AND	tmpEC.BenefitID = cppt.BenefitID
			AND tmpEC.InsuredTypeID = cppt.InsuredTypeID
			AND tmpEC.CoverageAmountID = cppt.TimesSalaryBenefitAmount
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitTypeID in (26,27,28)

---------
-- BenefitTypeID 29 (Core - Disability)

UPDATE tmpEC
SET PlanGroupCode = 'Option:' + cast(cpp.OptionID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN pbCoreDisabilityParameterOption cpp
			ON 	tmpEC.EmployerID = cpp.EmployerID
			AND tmpEC.PeriodID = cpp.PeriodID
			AND	tmpEC.BenefitID = cpp.BenefitID
			AND tmpEC.OptionID = cpp.OptionID
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitTypeID = 29

---------
-- BenefitTypeID 30 (Core - Retirement 401K)

-- No logic needed

---------

/************************************************************************
	Update BAFF codes from CoreDataReturn table
************************************************************************/

--Update BAFF Codes using Group codes

UPDATE tmpEC
SET BenefitBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN pbCoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = tmpEC.BenefitGroupCode
WHERE tmpEC.mapEmployersID = @intEmployersID

UPDATE tmpEC
SET PlanBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN pbCoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = tmpEC.PlanGroupCode
WHERE tmpEC.mapEmployersID = @intEmployersID

UPDATE tmpEC
SET TierBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN pbCoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = tmpEC.TierGroupCode
WHERE tmpEC.mapEmployersID = @intEmployersID

-----------------------------
UPDATE tmpEC
SET BenefitBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN pbCoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = 'BENEFIT'
WHERE tmpEC.mapEmployersID = @intEmployersID
AND tmpEC.BenefitBAFFCode is NULL

-----------------------------

UPDATE tmpEC
SET PlanBAFFCode = 
		CASE Status
			WHEN 'W' THEN '97'
			WHEN 'D' THEN '98'
			WHEN 'O' THEN '99'
			WHEN 'C' THEN 		CASE PlanCode
										WHEN 'PS2000' THEN '100'
										WHEN 'IUL' THEN '103'
										WHEN 'PSTERM' THEN '104'
										WHEN 'ISTD05' THEN '111'
										WHEN 'ACC' THEN '112'
										WHEN 'PSPLUS' THEN '113'
										WHEN 'HSI' THEN '114'
										WHEN 'CRILL' THEN '115'
										WHEN 'PS2KID' THEN '121'
										ELSE PlanBAFFCode
								END
			ELSE '0'
		END
FROM #tmpEC tmpEC
WHERE tmpEC.mapEmployersID  = @intEmployersID
--AND tmpEC.BenefitBAFFCode is NULL
/************************************************************/

INSERT INTO DataOutpbBAFFEmployeeCoverage
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
--		PersonsMapperID,
--		DependentsMapperID,
--		MapperID,
		RecordType,
		SSN,
		ProductsID,
		OptionsID,
		CoverageLevelsID,
		CoverageBeginDate,
		CoverageChangeDate,
		PayPeriodCost,
		GoalAmount,
		MonthlyCost,
		MonthlyPremium,
		Volume,
		EmployerKey,
		DataChangeDate,
		ProductStartDate,
		CarrierStartDate,
		CarrierTerminationDate,
		PayPeriodCostPosttax,
		MonthlyCostPosttax,
		TaxFlag,
		EmployeeGUID,
		AssignmentDate
)
  
SELECT   
	@intEmployersID,
	@intJobsID,
	@intFileLoadLogID,
	PersonID,																			--[PersonsID]
 	'EC',																				--[RecordType]
    t.SSN,  																			--[SSN]
    ISNULL(BenefitBAFFCode,'0') AS BenefitBAFFCode,										--[ProductsID]
    ISNULL(PlanBAFFCode,'99') AS PlanBAFFCode,											--[OptionsID]
    ISNULL(TierBAFFCode,'0') AS TierBAFFCode,											--[CoverageLevelsID]

    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[CoverageBeginDate]
    CONVERT(VARCHAR, Cast(CoverageChangeDate as datetime),101),  					--[CoverageChangeDate]
    
    CAST (ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10)),						--[PayPeriodCost]

	CASE benefitTypeID
		WHEN 23 THEN CAST (ISNULL(PreTaxPersonAnnualAmount,0) AS VARCHAR(10))
		ELSE '0.00'
	END,																				--[GoalAmount]
	
	CAST(ISNULL(PreTaxPersonAnnualAmount,0) / 12  AS VARCHAR(10)),						--[MonthlyCost]
	CAST((ISNULL(PreTaxPersonAnnualAmount,0) + ISNULL(AfterTaxPersonAnnualAmount,0)) / 12 AS VARCHAR(10)),  	--[MonthlyPremium]

	CASE benefitTypeID
		WHEN 23 THEN CAST(ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10))
		ELSE CAST(ISNULL(CoverageAmount,0) AS VARCHAR(10))
	END,																				--[Volume]

    t.SSN,  																			--[EmployerKey]
    CONVERT(VARCHAR, CAST(DataChangeDate as datetime),101),							--[DataChangeDate]
    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[ProductStartDate]
    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),						--[CarrierStartDate]
    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[CoverageCostChangeDate]
	CAST(ISNULL(AfterTaxPersonPayPeriodAmount,0) AS VARCHAR(10)), 						--[PayPeriodCostPosttax]
	CAST(ISNULL(AfterTaxPersonPayPeriodAmount,0) / 12  AS VARCHAR(10)), 				--[MonthlyCostPosttax]
	CASE TaxBasisId
		WHEN 0 THEN '1'
		ELSE '0'
	END,																				--[TaxFlag]
	t.SSN,																				--[EmployeeGUID]
    CONVERT(VARCHAR, Cast(DataChangeDate as datetime),101)	 						--[AssignmentDate]

from #tmpEC t
--		INNER JOIN carpbBAFFProducts car
--					ON 	car.mapJobsID = @intJobsID
--					AND	t.BenefitBAFFCode = car.ProductsID
Where BenefitTypeID in ('23','25','26','27','28','29','30')
/*
WHERE (BenefitBAFFCode is not null)
or (PlanBAFFCode is not null)
or (TierBAFFCode is not null)
*/
ORDER BY t.SSN


/************************************************************************
	Insert rows for non-Core products. These products will not have
	BAFF codes in plane.biz so we concatinate BenefitTypeID and BenefitID
************************************************************************/

INSERT INTO DataOutpbBAFFEmployeeCoverage
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
--		PersonsMapperID,
--		DependentsMapperID,
--		MapperID,
		RecordType,
		SSN,
		ProductsID,
		OptionsID,
		CoverageLevelsID,
		CoverageBeginDate,
		CoverageChangeDate,
		PayPeriodCost,
		GoalAmount,
		MonthlyCost,
		MonthlyPremium,
		Volume,
		EmployerKey,
		DataChangeDate,
		ProductStartDate,
		CarrierStartDate,
		CarrierTerminationDate,
		PayPeriodCostPosttax,
		MonthlyCostPosttax,
		TaxFlag,
		EmployeeGUID,
		AssignmentDate
)
  
SELECT   
	@intEmployersID,
	@intJobsID,
	@intFileLoadLogID,
	PersonID,																			--[PersonsID]
 	'EC',																				--[RecordType]
    t.SSN,  																			--[SSN]
    (CAST(BenefitTypeID as varchar(5)) + CAST(BenefitID as varchar(5)))  AS BenefitBAFFCode,	--[ProductsID]
    ISNULL(PlanBAFFCode,'0') AS PlanBAFFCode,											--[OptionsID]
    ISNULL(TierBAFFCode,'0') AS TierBAFFCode,											--[CoverageLevelsID]

    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[CoverageBeginDate]
    CONVERT(VARCHAR, Cast(CoverageChangeDate as datetime),101),  					--[CoverageChangeDate]
    
    CAST (ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10)),						--[PayPeriodCost]

	CASE benefitTypeID
		WHEN 23 THEN CAST (ISNULL(PreTaxPersonAnnualAmount,0) AS VARCHAR(10))
		ELSE '0.00'
	END,																				--[GoalAmount]
	
	CAST(ISNULL(PreTaxPersonAnnualAmount,0) / 12  AS VARCHAR(10)),						--[MonthlyCost]
	CAST((ISNULL(PreTaxPersonAnnualAmount,0) + ISNULL(AfterTaxPersonAnnualAmount,0)) / 12 AS VARCHAR(10)),  	--[MonthlyPremium]

	CASE benefitTypeID
		WHEN 23 THEN CAST(ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10))
		ELSE CAST(ISNULL(CoverageAmount,0) AS VARCHAR(10))
	END,																				--[Volume]

    t.SSN,  																			--[EmployerKey]
    CONVERT(VARCHAR, CAST(DataChangeDate as datetime),101),							--[DataChangeDate]
    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[ProductStartDate]
    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),						--[CarrierStartDate]
    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[CoverageCostChangeDate]
	CAST(ISNULL(AfterTaxPersonPayPeriodAmount,0) AS VARCHAR(10)), 						--[PayPeriodCostPosttax]
	CAST(ISNULL(AfterTaxPersonPayPeriodAmount,0) / 12  AS VARCHAR(10)), 				--[MonthlyCostPosttax]
	CASE TaxBasisId
		WHEN 0 THEN '1'
		ELSE '0'
	END,																				--[TaxFlag]
	t.SSN,																				--[EmployeeGUID]
    CONVERT(VARCHAR, Cast(DataChangeDate as datetime),101)	 						--[AssignmentDate]

from #tmpEC t
Where BenefitTypeID not in ('23','25','26','27','28','29','30')
ORDER BY t.SSN


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END



DROP TABLE  #tmpEC

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 6.6 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
