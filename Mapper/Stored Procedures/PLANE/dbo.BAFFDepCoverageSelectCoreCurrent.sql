if exists (select * from sysobjects where id = object_id(N'[dbo].[BAFFDepCoverageSelectCoreCurrent]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[BAFFDepCoverageSelectCoreCurrent]
GO

CREATE  PROCEDURE BAFFDepCoverageSelectCoreCurrent
           @EmployerID Int  
AS  
SET NOCOUNT ON  

--========
--declare @EmployerID int
--set @employerid = xxxxx

/*

This stored procedure is used as part of BAFF Generation process. This SP gets the Dependent Coverage records and
assigns BAFF codes for Benefit (Product), Plan (Option) and Tier (Coverage level)

Written: 5/22/2007 by Gopala

*/

CREATE TABLE #tmpEC (EmployerID int, PeriodID int, BenefitID int, PersonID int, SSN varchar(11), DepSSN varchar(11), DependentID int, CoverageBeginDate datetime, CoverageChangeDate datetime,
	PreTaxPersonPayPeriodAmount money, AfterTaxPersonPayPeriodAmount money, AfterTaxPersonAnnualAmount money, 
	PreTaxPersonAnnualAmount money, DataChangeDate datetime, TaxBasisID int, PlanCode varchar(10), InternalExternal char(1), benefitTypeID int, CoverageAmount money,
	PlanID int, TierID int, InsuredTypeID int, OptionID int, BenefitAmount money, TimesSalaryAmount money, RelationTypeID char(1), 
	CoverageAmountID int, BenefitBAFFCode varchar(5), PlanBAFFCode varchar(5), TierBAFFCode varchar(5), BenefitGroupCode varchar(50),
	PlanGroupCode varchar(50),TierGroupCode varchar(50))

INSERT INTO #tmpEC
SELECT   
      P.EmployerID,  
      cec.PeriodID,  
      '1',  
      P.PersonID,     
      P.SSN,  
      '' as DepSSN,  
	  PD.DependentID,  
--	  PD.ExternalKey,
	  Cast('07/01/2006' as datetime(8)) AS CoverageBeginDate,  
      Cast('07/01/2006' as datetime(8)) AS CoverageChangeDate,  
      ISNULL(cec.TotalPreTax, 0),
      ISNULL(cec.TotalAfterTax, 0),
      ISNULL(cec.TotalAfterTax, 0),
      ISNULL(cec.TotalPreTax, 0),
      Cast('07/01/2006' as datetime(8)) AS DataChangeDate,  
      '' as TaxBasisID,  
      '',  
      '',  
      CASE 
      		WHEN BAFFProductID in ('19','20') THEN '23'
      		WHEN BAFFProductID = '13' THEN '28'
      		WHEN BAFFProductID in ('1','2','3') THEN '25'
      		ELSE '26'
      END as benefitTypeID,  
      0 as CoverageAmount, 
      0 as PlanID,  
      0 as TierID,  
      0 as InsuredTypeID,  
      0 as OptionID,  
      0 as BenefitAmount,  
      0 as TimesSalaryAmount,  
      0,
--      
	  0, 		--CoverageAmountID
      ISNULL(BAFFproductid,'0') as BenefitBAFFCode, 	--BenefitBAFFCode,
      ISNULL(BAFFoptionid,'0') as PlanBAFFCode, 	--PlanBAFFCode,
      ISNULL(BAFFcoverageid,'0') as TierBAFFCode, 	--TierBAFCode,
      'BENEFIT',--BenefitGroupCode
      Null,		--PlanGroupCode
      Null 		--TierGroupCode


FROM PersonDependent pd
	INNER JOIN Person p
				ON	pd.EmployerID 			= p.EmployerID
				AND pd.PersonID 			= p.PersonID
	INNER JOIN COREEXISTINGCOVERAGE cec 
				ON	cec.EmployerID 			= p.EmployerID
				AND cec.EmployeeCode 		= p.ssn
				AND	cast(cec.DependentID as int)			= cast(pd.ExternalKey as int)
where cec.EmployerID = @employerid  
AND cec.BenefitTypeCode not in ('STD','LTD','CAN','CRIT','VMLIF')
and cec.DependentID > 0  
ORDER BY P.SSN, PD.DependentID


---------
SELECT 
      EmployerID,  
      PeriodID,  
      BenefitID,  
      PersonID,     
      SSN,  
      DepSSN,  
	  DependentID,  
	  Cast(CoverageBeginDate as datetime(8)) AS CoverageBeginDate,  
      Cast(CoverageChangeDate as datetime(8)) AS CoverageChangeDate,  
      ISNULL(PreTaxPersonPayPeriodAmount,0) as PreTaxPersonPayPeriodAmount,
      ISNULL(AfterTaxPersonPayPeriodAmount,0) as AfterTaxPersonPayPeriodAmount,  
      ISNULL(AfterTaxPersonAnnualAmount,0) as AfterTaxPersonAnnualAmount,
      ISNULL(PreTaxPersonAnnualAmount,0) as PreTaxPersonAnnualAmount,
      Cast(DataChangeDate as datetime(8)) AS DataChangeDate,  
      TaxBasisID,  
      PlanCode,  
      InternalExternal,  
      BenefitTypeID,  
      ISNULL(CoverageAmount,0) as CoverageAmount,
      PlanID,  
      TierID,  
      ISNULL(InsuredTypeID,0) as InsuredTypeID,
      OptionID,  
      ISNULL(BenefitAmount,0) as BenefitAmount,
      ISNULL(TimesSalaryAmount,0) as TimesSalaryAmount,
      RelationTypeID,
      ISNULL(BenefitBAFFCode,'') AS BenefitBAFFCode,
      ISNULL(PlanBAFFCode,'') AS PlanBAFFCode,
      ISNULL(TierBAFFCode,'') AS TierBAFFCode
from #tmpEC
ORDER BY SSN

DROP TABLE #tmpEC

GO