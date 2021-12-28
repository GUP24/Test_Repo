CREATE PROCEDURE stage.sp_pb_pbBAFFEmpCoverageSelectCoreCurrent
 @intEmployersID as Int ,
 @intJobsID as Int,
 @intFileLoadLogID as Int

AS  

/******************************************************************
Purpose :	This Proc will run insert into the DataOutpbBAFFEmployeeCoverage 
			table from the Plane.biz. (existing elections only)
			

Inputs  :   EmployersID
			JobsID
			FileLoadLogID
		
Returns :   None

Authors	:	Gopala				10/30/2008

History:	
			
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

SET @varStoredProc = 'sp_pb_pbBAFFEmpCoverageSelectCoreCurrent'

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
SELECT   
	  @intEmployersID,
      cec.EmployerID,  
      cec.PeriodID,  
      '1' as BenefitID,  
      P.PersonID,     
      P.SSN,  
      Cast('07/01/2008' as datetime) AS CoverageBeginDate,  
      Cast('07/01/2008' as datetime) AS CoverageChangeDate,  
      '0' as PlanCode,  
      ISNULL(cec.TotalPreTax, 0) as PreTaxPersonPayPeriodAmount,
      ISNULL(cec.TotalAfterTax, 0) as AfterTaxPersonPayPeriodAmount,
      TotalAfterTax  as AfterTaxPersonAnnualAmount, 
      TotalPreTax  as PreTaxPersonAnnualAmount,
      Cast('07/01/2008' as datetime) AS DataChangeDate,  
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
     
FROM pbPERSON p
INNER JOIN pbCOREEXISTINGCOVERAGE cec 
					on cec.EmployerID = p.EmployerID
					and cec.EmployeeCode = p.ssn
where cec.mapEmployersID = @intEmployersID  
AND	cec.mapJobsID  		 = @intJobsID
AND cec.BenefitTypeCode not in ('STD','LTD','CAN','CRIT','VMLIF')
and cec.DependentID IN ('', '0')
ORDER BY P.SSN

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
    t.SSN,  																				--[SSN]
    ISNULL(BenefitBAFFCode,'0') AS BenefitBAFFCode,										--[ProductsID]
    ISNULL(PlanBAFFCode,'99') AS PlanBAFFCode,											--[OptionsID]
    ISNULL(TierBAFFCode,'0') AS TierBAFFCode,											--[CoverageLevelsID]

    CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[CoverageBeginDate]
    CONVERT(VARCHAR, Cast(CoverageChangeDate as datetime),101),  					--[CoverageChangeDate]
    CAST (ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10)),						--[PayPeriodCost]

	CASE benefitTypeID
		WHEN 23 THEN CAST (ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10))
		ELSE '0.00'
	END,																				--[GoalAmount]
	
	CAST(ISNULL(PreTaxPersonAnnualAmount,0) / 12  AS VARCHAR(10)),						--[MonthlyCost]
	CAST((ISNULL(PreTaxPersonAnnualAmount,0) + ISNULL(AfterTaxPersonAnnualAmount,0)) / 12 AS VARCHAR(10)),  	--[MonthlyPremium]

	CASE benefitTypeID
		WHEN 23 THEN CAST(ISNULL(PreTaxPersonPayPeriodAmount,0) AS VARCHAR(10))
		ELSE CAST(ISNULL(CoverageAmount,0) AS VARCHAR(10))
	END,																				--[Volume]

    SSN,  																				--[EmployerKey]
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
/*
		INNER JOIN carpbBAFFProducts car
					ON 	car.mapJobsID = @intJobsID
					AND	t.BenefitBAFFCode = car.ProductsID
*/
Where BenefitTypeID in ('23','25','26','27','28','29','30')
/*
WHERE (BenefitBAFFCode is not null)
or (PlanBAFFCode is not null)
or (TierBAFFCode is not null)
*/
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
