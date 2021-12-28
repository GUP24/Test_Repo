if exists (select * from sysobjects where id = object_id(N'[dbo].[BAFFBenPercentageSelectCoreCurrent]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[BAFFBenPercentageSelectCoreCurrent]
GO

CREATE  PROCEDURE BAFFBenPercentageSelectCoreCurrent
           @EmployerID Int  
AS  
SET NOCOUNT ON  

--========
--declare @EmployerID int
--set @employerid = xxxxx

/*

This stored procedure is used as part of BAFF Generation process. This SP gets the Beneficiary percentage records and
assigns BAFF codes for Benefit (Product), Plan (Option) and Tier (Coverage level)

Written: 5/22/2007 by Gopala

*/

CREATE TABLE #tmpEC (SSN varchar(11), EmployerID int, PeriodID int, BenefitID int, PersonID int, dependentid int, rankingid int, 
	split int, CoverageAmount money,
	PlanID int, TierID int, InsuredTypeID int, OptionID int, BenefitAmount money, TimesSalaryAmount money, benefitTypeID int, 
	CoverageAmountID int, BenefitBAFFCode varchar(5), PlanBAFFCode varchar(5), TierBAFFCode varchar(5), BenefitGroupCode varchar(50),
	PlanGroupCode varchar(50),TierGroupCode varchar(50))

INSERT INTO #tmpEC
SELECT   
	P.SSN,  
	SIB.employerid,  
	SIB.periodID,  
	SIB.BenefitID,  
	SIB.PersonID,  
	SIB.dependentid,  
	SIB.rankingid,   
	SIB.split,  
	ISNULL(SICL.CoverageAmount, 0),
	SICM.PlanID,  
	SICM.TierID,  
	SICL.InsuredTypeID,  
	SICDB.OptionID,  
	ISNULL(SICDB.BenefitAmount, 0),
	ISNULL(SICL.TimesSalaryAmount, 0),
	SI.BenefitTypeID,  
--      
	  0, 		--CoverageAmountID
      Null, 	--BenefitBAFFCode,
      Null, 	--PlanBAFFCode,
      Null, 	--TierBAFCode,
      'BENEFIT',--BenefitGroupCode
      Null,		--PlanGroupCode
      Null 		--TierGroupCode
      
from selectionitembeneficiary SIB   
join Person P  
on P.EmployerID = SIB.EmployerId  
and P.PersonID = SIB.PersonID  
join SelectionItem SI  
on SI.EmployerID = SIB.EmployerID  
and SI.PeriodID = SIB.PeriodID  
and SI.BenefitID = SIB.BenefitID  
and SI.PersonID = SIB.PersonID  
and SI.DependentID = SIB.DependentID  
left outer join SelectionItemCoreMultiLevelCoverage SICM  
  on  SIB.EmployerID = SICM.EmployerID  
  and  SIB.PeriodID = SICM.PeriodID  
  and  SIB.BenefitID = SICM.BenefitID  
  and  SIB.PersonID = SICM.PersonID  
  and  SIB.DependentID = SICM.DependentID  
left outer join SelectionItemCoreDisability SICDB  
  on  SIB.EmployerID = SICDB.EmployerID  
  and  SIB.PeriodID = SICDB.PeriodID  
  and  SIB.BenefitID = SICDB.BenefitID  
  and  SIB.PersonID = SICDB.PersonID  
  and  SIB.DependentID = SICDB.DependentID  
left outer join SelectionItemCoreLife SICL  
  on  SIB.EmployerID = SICL.EmployerID  
  and  SIB.PeriodID = SICL.PeriodID  
  and  SIB.BenefitID = SICL.BenefitID  
  and  SIB.PersonID = SICL.PersonID  
  and  SIB.DependentID = SICL.DependentID  
left outer join SelectionItemCoreFSA SICFSA  
  on  SIB.EmployerID = SICFSA.EmployerID  
  and  SIB.PeriodID = SICFSA.PeriodID  
  and  SIB.BenefitID = SICFSA.BenefitID  
  and  SIB.PersonID = SICFSA.PersonID  
  and  SIB.DependentID = SICFSA.DependentID  
where sib.employerid = @EmployerId  

---------
-- BenefitType 23 (Core - FSA)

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
-- BenefitType 26, 27, 28 (Core - Basic, Supplemental)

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
SET TierGroupCode = 'INSURED:' + cast(cppt.InsuredTypeID as varchar) + '-COVERAGEAMOUNT:' + '0'
FROM #tmpEC tmpEC
	INNER JOIN CoreLifeParameterInsuredCoverageAmounts cppt
			ON 	tmpEC.EmployerID = cppt.EmployerID
			AND tmpEC.PeriodID = cppt.PeriodID
			AND	tmpEC.BenefitID = cppt.BenefitID
			AND tmpEC.InsuredTypeID = cppt.InsuredTypeID
			AND tmpEC.CoverageAmountID = 0
WHERE tmpEC.EmployerID = @EmployerID
AND tmpEC.BenefitTypeID in (26,27,28)

---------
-- BenefitType 29 (Core - Disability)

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
-- BenefitType 30 (Core - Retirement 401K)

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

--------------

SELECT 
	SSN,  
	employerid,  
	periodID,  
	BenefitID,  
	PersonID,  
	dependentid,  
	rankingid,   
	split,  
	ISNULL(CoverageAmount,0) as CoverageAmount,
	PlanID,  
	TierID,  
	ISNULL(InsuredTypeID,0) as InsuredTypeID,
	OptionID,  
	ISNULL(BenefitAmount,0) as BenefitAmount,
	ISNULL(TimesSalaryAmount,0) as TimesSalaryAmount,
	BenefitTypeID,  
    ISNULL(BenefitBAFFCode,'0') AS BenefitBAFFCode,
    ISNULL(PlanBAFFCode,'0') AS PlanBAFFCode,
    ISNULL(TierBAFFCode,'0') AS TierBAFFCode
from #tmpEC
ORDER by SSN

DROP TABLE #tmpEC

GO
