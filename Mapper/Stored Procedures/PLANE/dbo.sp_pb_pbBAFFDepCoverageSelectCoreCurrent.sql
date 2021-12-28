CREATE PROCEDURE stage.sp_pb_pbBAFFDepCoverageSelectCoreCurrent
 @intEmployersID as Int ,
 @intJobsID as Int,
 @intFileLoadLogID as Int

AS  

/******************************************************************
Purpose :	This Proc will run insert into the DataOutpbBAFFDependentCoverage 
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

SET @varStoredProc = 'sp_pb_pbBAFFDepCoverageSelectCoreCurrent'

SET NOCOUNT ON

/************************************************************************
	Create temp table and retrieve all new coverage records
************************************************************************/
CREATE TABLE #tmpEC (mapEmployersID int, EmployerID int, PeriodID int, BenefitID int, PersonID int, SSN varchar(11), DepSSN varchar(11), DependentID int, CoverageBeginDate datetime, CoverageChangeDate datetime,
	PreTaxPersonPayPeriodAmount money, AfterTaxPersonPayPeriodAmount money, AfterTaxPersonAnnualAmount money, 
	PreTaxPersonAnnualAmount money, DataChangeDate datetime, TaxBasisID int, PlanCode varchar(10), InternalExternal char(1), benefitTypeID int, CoverageAmount money,
	PlanID int, TierID int, InsuredTypeID int, OptionID int, BenefitAmount money, TimesSalaryAmount money, RelationTypeID char(1), 
	CoverageAmountID int, BenefitBAFFCode varchar(5), PlanBAFFCode varchar(5), TierBAFFCode varchar(5), BenefitGroupCode varchar(50),
	PlanGroupCode varchar(50),TierGroupCode varchar(50))

INSERT INTO #tmpEC
SELECT   
	  @intEmployersID,
      P.EmployerID,  
      cec.PeriodID,  
      '1',  
      P.PersonID,     
      P.SSN,  
      '' as DepSSN,  
	  PD.DependentID,  
--	  PD.ExternalKey,
	  Cast('07/01/2008' as datetime) AS CoverageBeginDate,  
      Cast('07/01/2008' as datetime) AS CoverageChangeDate,  
      ISNULL(cec.TotalPreTax, 0),
      ISNULL(cec.TotalAfterTax, 0),
      ISNULL(cec.TotalAfterTax, 0),
      ISNULL(cec.TotalPreTax, 0),
      Cast('07/01/2008' as datetime) AS DataChangeDate,  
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
      ISNULL(BAFFproductid,'0') as BenefitBAFFCode, --BenefitBAFFCode,
      ISNULL(BAFFoptionid,'0') as PlanBAFFCode, 	--PlanBAFFCode,
      ISNULL(BAFFcoverageid,'0') as TierBAFFCode, 	--TierBAFCode,
      'BENEFIT',--BenefitGroupCode
      Null,		--PlanGroupCode
      Null 		--TierGroupCode


FROM pbPersonDependent pd
	INNER JOIN pbPerson p
				ON	pd.EmployerID 			= p.EmployerID
				AND pd.PersonID 			= p.PersonID
	INNER JOIN pbCOREEXISTINGCOVERAGE cec 
				ON	cec.EmployerID 			= p.EmployerID
				AND cec.EmployeeCode 		= p.ssn
				AND	cast(cec.DependentID as int)			= cast(pd.ExternalKey as int)
where cec.mapEmployersID = @intEmployersID  
AND	  cec.mapJobsID  = @intJobsID
AND cec.BenefitTypeCode not in ('STD','LTD','CAN','CRIT','VMLIF')
and cec.DependentID > 0  
ORDER BY P.SSN, PD.DependentID


/************************************************************/

INSERT INTO DataOutpbBAFFDependentCoverage
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
--		PersonsMapperID,
--		DependentsMapperID,
--		MapperID,
		RecordType,
		ProductsID,
		OptionsID,
		DependentsID,
		CoverageBeginDate,
		CoverageChangeDate,
		DataChangeDate,
		ProductStartDate
--		EmployeeGUID,
--		DependentGUID
)

SELECT 
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		PersonID,																			--[PersonsID]
		'DC',																				--[RecordType]
	  	ISNULL(BenefitBAFFCode,'0') AS BenefitBAFFCode,
	  	ISNULL(PlanBAFFCode,'0') AS PlanBAFFCode,
	  	RTRIM(PersonID) + '' + RTRIM(DependentID),  
		CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101),  						--[CoverageBeginDate]
		CONVERT(VARCHAR, Cast(CoverageChangeDate as datetime),101),  					--[CoverageChangeDate]
    	CONVERT(VARCHAR, CAST(DataChangeDate as datetime),101),							--[DataChangeDate]
		CONVERT(VARCHAR, Cast(CoverageBeginDate as datetime),101)  						--[CoverageBeginDate]
--		SSN,																				--[EmployeeGUID]
--		DepSSN
from #tmpEC t
--		INNER JOIN carpbBAFFProducts car
--					ON 	car.mapJobsID = @intJobsID
--					AND	t.BenefitBAFFCode = car.ProductsID

WHERE (BenefitBAFFCode is not null)
or (PlanBAFFCode is not null)
or (TierBAFFCode is not null)
ORDER BY SSN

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
