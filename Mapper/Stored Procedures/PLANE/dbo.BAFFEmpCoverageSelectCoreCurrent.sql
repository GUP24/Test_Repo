if exists (select * from sysobjects where id = object_id(N'[dbo].[BAFFEmpCoverageSelectCoreCurrent]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[BAFFEmpCoverageSelectCoreCurrent]
GO

CREATE  PROCEDURE BAFFEmpCoverageSelectCoreCurrent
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
SELECT   
      cec.EmployerID,  
      cec.PeriodID,  
      '1' as BenefitID,  
      P.PersonID,     
      P.SSN,  
      Cast('07/01/2006' as datetime(8)) AS CoverageBeginDate,  
      Cast('07/01/2006' as datetime(8)) AS CoverageChangeDate,  
      0 as PlanCode,  
      ISNULL(cec.TotalPreTax, 0) as PreTaxPersonPayPeriodAmount,
      ISNULL(cec.TotalAfterTax, 0) as AfterTaxPersonPayPeriodAmount,
      TotalAfterTax  as AfterTaxPersonAnnualAmount, 
      TotalPreTax  as PreTaxPersonAnnualAmount,
      Cast('07/01/2006' as datetime(8)) AS DataChangeDate,  
      '' as TaxBasisID,  
      CASE 
      		WHEN BAFFProductID in ('19','20') THEN '23'
      		WHEN BAFFProductID = '13' THEN '28'
      		WHEN BAFFProductID in ('1','2','3') THEN '25'
      		ELSE '26'
      END as benefitTypeID,  
      '' as InternalExternal,  
      0 as CoverageAmount,  
      0 as PlanID,  
      0 as TierID,  
      0 as InsuredTypeID,  
      0 as OptionID,  
      0 as BenefitAmount,  
      0 as TimesSalaryAmount,  
      CASE  WHEN BAFFoptionid = '99' THEN '0' ELSE 'C' END as Status,
--      
	  0, 		--CoverageAmountID
      ISNULL(BAFFproductid,'0') as BenefitBAFFCode, 	--BenefitBAFFCode,
      ISNULL(BAFFoptionid,'0') as PlanBAFFCode, 	--PlanBAFFCode,
      ISNULL(BAFFcoverageid,'0') as TierBAFFCode, 	--TierBAFCode,
      'BENEFIT',--BenefitGroupCode
      Null,		--PlanGroupCode
      Null 		--TierGroupCode
     
FROM PERSON p
INNER JOIN COREEXISTINGCOVERAGE cec 
					on cec.EmployerID = p.EmployerID
					and cec.EmployeeCode = p.ssn
where cec.EmployerID = @EmployerID  
AND cec.BenefitTypeCode not in ('STD','LTD','CAN','CRIT','VMLIF')
and cec.DependentID IN ('', '0')
ORDER BY SSN

-------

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
      ISNULL(PlanBAFFCode,'0') AS PlanBAFFCode,
      ISNULL(TierBAFFCode,'0') AS TierBAFFCode
from #tmpEC
/*
WHERE (BenefitBAFFCode is not null)
or (PlanBAFFCode is not null)
or (TierBAFFCode is not null)
*/
ORDER BY SSN

DROP TABLE #tmpEC

GO