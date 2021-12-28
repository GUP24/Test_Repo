if exists (select * from sysobjects where id = object_id(N'[dbo].[BAFFEmpCoverageSelectCore]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[BAFFEmpCoverageSelectCore]
GO

CREATE  PROCEDURE BAFFEmpCoverageSelectCore
           @EmployerID Int  
AS  
SET NOCOUNT ON  

--========
--declare @EmployerID int
--set @employerid = xxxxx

/*

This stored procedure is used as part of BAFF Generation process. This SP gets the Employee Coverage records and
assigns BAFF codes for Benefit (Product), Plan (Option) and Tier (Coverage level)

Written: 5/22/2007 by Gopala

*/


CREATE TABLE #tmpEC (EmployerID int, PeriodID int, BenefitID int, PersonID int, SSN varchar(11), CoverageBeginDate datetime, CoverageChangeDate datetime,
	PlanCode varchar(10), PreTaxPersonPayPeriodAmount money, AfterTaxPersonPayPeriodAmount money, AfterTaxPersonAnnualAmount money, 
	PreTaxPersonAnnualAmount money, DataChangeDate datetime, TaxBasisID int, benefitTypeID int, InternalExternal char(1), CoverageAmount money,
	PlanID int, TierID int, InsuredTypeID int, OptionID int, BenefitAmount money, TimesSalaryAmount money, Status char(1), 
	CoverageAmountID int, BenefitBAFFCode varchar(5), PlanBAFFCode varchar(5), TierBAFFCode varchar(5), BenefitGroupCode varchar(50),
	PlanGroupCode varchar(50),TierGroupCode varchar(50))

INSERT INTO #tmpEC
select   
      SI.EmployerID,  
      SI.PeriodID,  
      SI.BenefitID,  
      P.PersonID,     
      P.SSN,  
      Cast(SI.CoverageBeginDate as datetime(8)) AS CoverageBeginDate,  
      Cast(SI.CoverageChangeDate as datetime(8)) AS CoverageChangeDate,  
      SI.PlanCode,  
--      ISNULL(SI.PreTaxPersonPayPeriodAmount, 0),
      ISNULL(SI.PreTaxPersonAnnualAmount, 0),
      ISNULL(SI.AfterTaxPersonPayPeriodAmount, 0),
      ISNULL(SI.AfterTaxPersonAnnualAmount, 0), 
      ISNULL(SI.PreTaxPersonAnnualAmount, 0),
      Cast(SI.DataChangeDate as datetime(8)) AS DataChangeDate,  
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
      
from SelectionItem SI  
  
join Person P  
on P.EmployerID = SI.EmployerId  
 and P.PersonID = SI.PersonID  
  
join UPCBenefitType UBT  
on   SI.BenefitTypeId = UBT.BenefitTypeID  
  
left outer join SelectionItemCoreMultiLevelCoverage SICM  
  on  SI.EmployerID = SICM.EmployerID  
  and  SI.PeriodID = SICM.PeriodID  
  and  SI.BenefitID = SICM.BenefitID  
  and  SI.PersonID = SICM.PersonID  
  and  SI.DependentID = SICM.DependentID  
left outer join SelectionItemCoreDisability SICDB  
  on  SI.EmployerID = SICDB.EmployerID  
  and  SI.PeriodID = SICDB.PeriodID  
  and  SI.BenefitID = SICDB.BenefitID  
  and  SI.PersonID = SICDB.PersonID  
  and  SI.DependentID = SICDB.DependentID  
left outer join SelectionItemCoreLife SICL  
  on  SI.EmployerID = SICL.EmployerID  
  and  SI.PeriodID = SICL.PeriodID  
  and  SI.BenefitID = SICL.BenefitID  
  and  SI.PersonID = SICL.PersonID  
  and  SI.DependentID = SICL.DependentID  
left outer join SelectionItemCoreFSA SICFSA  
  on  SI.EmployerID = SICFSA.EmployerID  
  and  SI.PeriodID = SICFSA.PeriodID  
  and  SI.BenefitID = SICFSA.BenefitID  
  and  SI.PersonID = SICFSA.PersonID  
  and  SI.DependentID = SICFSA.DependentID  

where   
        SI.EmployerID = @EmployerID  
and SI.DependentID = 0  
  
---------
-- BenefitTypeID 23 (Core - FSA)

UPDATE tmpEC
SET PlanGroupCode = 'PLAN'
FROM #tmpEC tmpEC
	INNER JOIN CoreFSAParameter cpp
			ON 	tmpEC.EmployerID = cpp.EmployerID
			AND tmpEC.PeriodID = cpp.PeriodID
			AND	tmpEC.BenefitID = cpp.BenefitID
			AND cpp.FSATypeID IN (0,1)
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID = 23

---------
-- BenefitTypeID 25 (Core - Multilevel Coverage)

UPDATE tmpEC
SET PlanGroupCode = 'PLAN:' + cast(cpp.PlanID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN CoreMultiLevelCoverageParameterPlan cpp
			ON 	tmpEC.EmployerID 	= cpp.EmployerID
			AND tmpEC.PeriodID 		= cpp.PeriodID
			AND	tmpEC.BenefitID 	= cpp.BenefitID
			AND tmpEC.PlanID 		= cpp.PlanID
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID = 25

UPDATE tmpEC
SET TierGroupCode = 'PLAN:' + cast(cppt.PlanID as varchar) + '-TIER:' + cast(cppt.TierID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN CoreMultiLevelCoverageParameterPlanTier cppt
			ON 	tmpEC.EmployerID 	= cppt.EmployerID
			AND tmpEC.PeriodID 		= cppt.PeriodID
			AND	tmpEC.BenefitID 	= cppt.BenefitID
			AND tmpEC.PlanID 		= cppt.PlanID
			AND tmpEC.TierID 		= cppt.TierID
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID = 25


---------
-- BenefitTypeID 26, 27, 28 (Core - Basic, Supplemental)

UPDATE tmpEC
SET PlanGroupCode = 'INSURED:' + cast(cpp.InsuredTypeID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN CoreLifeParameterInsured cpp
			ON 	tmpEC.EmployerID = cpp.EmployerID
			AND tmpEC.PeriodID = cpp.PeriodID
			AND	tmpEC.BenefitID = cpp.BenefitID
			AND tmpEC.InsuredTypeID = cpp.InsuredTypeID
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID in (26,27,28)

UPDATE tmpEC
SET TierGroupCode = 'INSURED:' + cast(cppt.InsuredTypeID as varchar) + '-COVERAGEAMOUNT:' + cast(cppt.CoverageAmountID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN CoreLifeParameterInsuredCoverageAmounts cppt
			ON 	tmpEC.EmployerID = cppt.EmployerID
			AND tmpEC.PeriodID = cppt.PeriodID
			AND	tmpEC.BenefitID = cppt.BenefitID
			AND tmpEC.InsuredTypeID = cppt.InsuredTypeID
			AND tmpEC.CoverageAmountID = cppt.TimesSalaryBenefitAmount
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID in (26,27,28)

---------
-- BenefitTypeID 29 (Core - Disability)

UPDATE tmpEC
SET PlanGroupCode = 'Option:' + cast(cpp.OptionID as varchar)
FROM #tmpEC tmpEC
	INNER JOIN CoreDisabilityParameterOption cpp
			ON 	tmpEC.EmployerID = cpp.EmployerID
			AND tmpEC.PeriodID = cpp.PeriodID
			AND	tmpEC.BenefitID = cpp.BenefitID
			AND tmpEC.OptionID = cpp.OptionID
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID = 29

---------
-- BenefitTypeID 30 (Core - Retirement 401K)

-- No logic needed

---------
--Update BAFF Codes using Group codes

UPDATE tmpEC
SET BenefitBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN CoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = tmpEC.BenefitGroupCode
WHERE tmpEC.EmployerID = @EmployerID

UPDATE tmpEC
SET PlanBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN CoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = tmpEC.PlanGroupCode
WHERE tmpEC.EmployerID = @EmployerID

UPDATE tmpEC
SET TierBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN CoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = tmpEC.TierGroupCode
WHERE tmpEC.EmployerID = @EmployerID

-----------------------------
UPDATE tmpEC
SET BenefitBAFFCode = cdr.BAFFCode
FROM #tmpEC tmpEC
	INNER JOIN CoreDataReturn cdr
		ON 	cdr.EmployerID = tmpEC.EmployerID
		AND cdr.PeriodID = tmpEC.PeriodID
		AND	cdr.BenefitID = tmpEC.BenefitID
		AND	cdr.GroupCode = 'BENEFIT'
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitBAFFCode is NULL

-----------------------------
SELECT 
      EmployerID,  
      PeriodID,  
      BenefitID,  
      PersonID,     
      SSN,  
      Cast(CoverageBeginDate as datetime(8)) AS CoverageBeginDate,  
      Cast(CoverageChangeDate as datetime(8)) AS CoverageChangeDate,  
      PlanCode,  
      ISNULL(PreTaxPersonPayPeriodAmount,0) as PreTaxPersonPayPeriodAmount,
      ISNULL(AfterTaxPersonPayPeriodAmount,0) as AfterTaxPersonPayPeriodAmount,
      ISNULL(AfterTaxPersonAnnualAmount,0) as AfterTaxPersonAnnualAmount,
      ISNULL(PreTaxPersonAnnualAmount,0) as PreTaxPersonAnnualAmount,
      Cast(DataChangeDate as datetime(8)) AS DataChangeDate,  
      TaxBasisID,  
      benefitTypeID,  
      InternalExternal,  
      ISNULL(CoverageAmount,0) as CoverageAmount,
      PlanID,  
      TierID,  
      ISNULL(InsuredTypeID,0) as InsuredTypeID,  
      OptionID,  
      ISNULL(BenefitAmount,0) as BenefitAmount,  
      ISNULL(TimesSalaryAmount,0) as TimesSalaryAmount,
      Status,
      ISNULL(BenefitBAFFCode,'0') AS BenefitBAFFCode,
      ISNULL(PlanBAFFCode,'99') AS PlanBAFFCode,
      ISNULL(TierBAFFCode,'0') AS TierBAFFCode
from #tmpEC
Where BenefitTypeID in ('23','25','26','27','28','29','30')
/*
WHERE (BenefitBAFFCode is not null)
or (PlanBAFFCode is not null)
or (TierBAFFCode is not null)
*/
ORDER BY SSN

DROP TABLE #tmpEC

GO