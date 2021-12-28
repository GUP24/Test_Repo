


CREATE PROCEDURE [stage].[sp_JobLogic_NISD_P02_PatchFor_DynamicMapping]      

      (      

       @intClientID     as int,      

       @intJobID  as int,      

       @intSystemID  as int,      

       @intJobRunLogID  as int,      

       @intTestMode     as int,      

       @intAuditMode    as int,      

       @intTrackChanges as int       

      )  

  

AS  


BEGIN


-- error out existing P02DED
UPDATE d
SET mapErrorCode = '321'
--SELECT *
FROM DataIOGeneric d
WHERE mapJobID = 4227
AND mapRecordType = 'P02DED'
and mapErrorCode IS NULL



--Supp Life

DECLARE @intEmployersID INT = 7003

DECLARE @intJobsID INT = @intJobID


DECLARE @intFileLoadLogID INT = @intJobRunLogID
DECLARE @dteJobRunDate DATETIME = '06/23/2016'
DECLARE @varGeneric varchar(255) = ''
DECLARE @varPolicyNumber varchar (50) = ''
DECLARE @varPlanYear varchar (25) = ''


INSERT INTO DataIOGeneric
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,KeyField1
	,KeyField2
	,KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	,Field7
	,Field8
	,Field9
	,Field10
	,Field11
	,Field12
	,Field13
	,Field14
	,Field15
	,Field16
	,Field17
	,Field18
	,Field70
)

SELECT DISTINCT 
	 GetDate()
	,@intJobID
	,@intJobRunLogID
	,'0'
	,@intSystemID
	,@intClientID
	,'P02DED'
	,ME.MemberID
	,ME.MemberID
	,MC.BenefitID
	,RIGHT('000000' + MA.ClientKey,6)
	,RIGHT('0000' + ISNULL(carPayroll.DeductionCode,SuppLifeDeductionCode),4)
	,CASE 
WHEN MC.PlanID = '137704' THEN CAST(MC.PayPeriodCost1 AS VARCHAR)  
WHEN MC.PlanID = '137702' THEN CAST(MC.PayPeriodCost2 AS VARCHAR)
WHEN carPayroll.DeductionCode = '8903' THEN '0.00'
WHEN carPayroll.DeductionCode IN ('8162','8163') THEN CAST(MC.SubscriberCost AS VARCHAR)
WHEN carPayrollSupp.SuppLifeDeductionCode = '2161' AND MC.SubscriberCost <= '8.10' THEN CAST(MC.SubscriberCost AS VARCHAR)
WHEN carPayrollSupp.SuppLifeDeductionCode = '2161' AND MC.SubscriberCost > '8.10' THEN '8.10'
WHEN carPayrollSupp.SuppLifeDeductionCode = '8161' AND MC.SubscriberCost <= '8.10' THEN '0'
WHEN carPayrollSupp.SuppLifeDeductionCode = '8161' AND MC.SubscriberCost > '8.10' THEN CAST(MC.SubscriberCost-'8.10' AS VARCHAR)
ELSE CAST(MC.SubscriberCost AS VARCHAR)
END
	,CAST(MC.EmployerCost AS VARCHAR)

	,CASE 
WHEN DAY(ME.HireDate) = 1 THEN CONVERT(VARCHAR(10),ME.HireDate,101)
ELSE CONVERT(VARCHAR(10),DATEADD(DAY,-DAY(DATEADD(MONTH,1,ME.HireDate))+1,(DATEADD(MONTH,1,ME.HireDate))),101)
END
	,CONVERT(VARCHAR(10),DATEADD(DAY,-DAY(MC.CoverageEndDate),MC.CoverageEndDate),101)
	,CASE
WHEN MC.CoverageBeginDate >=MC.CoverageChangeDate THEN
        CASE 
        WHEN MC.CoverageBeginDate >= MC.CoverageCostChangeDate THEN
                CONVERT(VARCHAR(10),MC.CoverageBeginDate,101)
        ELSE
                CONVERT(VARCHAR(10),MC.CoverageCostChangeDate,101)
        END
WHEN MC.CoverageChangeDate >=MC.CoverageCostChangeDate THEN 
        CONVERT(VARCHAR(10),MC.CoverageChangeDate,101)
ELSE
        CONVERT(VARCHAR(10),MC.CoverageCostChangeDate,101)
END
	,CASE
WHEN MC.CoverageEndDate is NULL THEN CONVERT(VARCHAR(10),'12/31/9999',101)
ELSE
CONVERT(VARCHAR(10),MC.CoverageEndDate,101)
END
	,NULL
	,ME.NameFirst
	,ME.NameLast
	,LEFT(CBP.PlanName,100)
	,CASE
WHEN ME.PayCycleCode=635  THEN  'BW'
WHEN ME.PayCycleCode=541  THEN  'BW'
ELSE NULL
END
	,carPayroll.HealthInsCarrier
	,carPayroll.HealthInsPlan
	,carPayroll.HealthInsCoverage
	,carPayroll.HealthInsLevel
	,MC.PlanID
	,'Supp-Life'
FROM	DataIOMember ME
LEFT JOIN DataIOMemberAdditionalInfo MA	
	ON	ME.MemberID	= MA.MemberID
	AND	ME.mapJobID	= MA.mapJobID
	AND MA.mapErrorCode IS NULL 
INNER JOIN DataIOMemberCoverage MC	
	ON	MC.MemberID	= ME.MemberID
	AND	MC.mapJobID	= ME.mapJobID
	AND MC.mapErrorCode IS NULL 
	AND MC.TerminationDate >= DATEADD(DAY,31,GetDate())
	AND MC.PendingCoverageFlag=0 
	AND (ISNULL(MC.SubscriberCost,'0.00') > '0.00' OR MC.PlanID IN (68758,68790,69111))
LEFT JOIN DataIOClientBenefitPlan CBP
	ON	MC.PlanID	= CBP.PlanID
	AND	MC.mapJobID	= CBP.mapJobID
INNER JOIN carNISDP02_2016 carPayroll
	ON	MC.PlanID	= carPayroll.PlanID
	AND	(MC.TierId= carPayroll.TierID OR carPayroll.TierID is null)
	AND	(MC.CoverageAmount1 = carPayroll.CoverageAmount1 OR (carPayroll.CoverageAmount1 IS NULL AND carPayroll.SuppLifeLevel IS NOT NULL ))
	AND (MA.TobaccoUserFlag= carPayroll.TobaccoUser OR carPayroll.TobaccoUser IS NULL)
	AND (DATEDIFF(Year,ME.BirthDate,Getdate()) >= carPayroll.AgeMin   or carPayroll.AgeMin IS NULL) 
	AND (DATEDIFF(Year,ME.BirthDate,Getdate()) <= carPayroll.AgeMAX   or carPayroll.AgeMAX IS NULL) 
	AND (ME.PayCycleCode= carPayroll.PayCycleCode OR carPayroll.PayCycleCode IS NULL)
	AND (carPayroll.TaxShelterPlanID IS NULL OR EXISTS (SELECT PlanId FROM DataIOMemberCoverage WHERE MemberId=MC.MemberId AND PlanID=carPayroll.TaxShelterPlanID and mapErrorCode IS NULL AND TerminationDate >= DATEADD(DAY,31,GetDate()) AND PendingCoverageFlag=0 AND mapJobId=@intJobID  ))
LEFT JOIN carNISDPayroll_SuppLife_2016 carPayrollSupp
	ON	carPayrollSupp.PlanID	= carPayroll.PlanID
	AND carPayrollSupp.mapJobID	= @intJobID
	AND	carPayrollSupp.TaxShelterPlanId=carPayroll.TaxShelterPlanId
	AND carPayroll.DeductionCode IS NULL
	AND	(MC.CoverageAmount1>= carPayrollSupp.CoverageAmount1Min OR carPayrollSupp.CoverageAmount1Min is null)
	AND	(MC.CoverageAmount1<= carPayrollSupp.CoverageAmount1Max OR carPayrollSupp.CoverageAmount1Max is null)
	AND EXISTS (SELECT PlanId FROM DataIOMemberCoverage WHERE MemberId=MC.MemberId AND PlanID=carPayrollSupp.AddLifePlanID and mapErrorCode IS NULL AND TerminationDate >= DATEADD(DAY,31,GetDate()) AND PendingCoverageFlag=0 AND mapJobId=@intJobID)
WHERE ME.EmploymentStatusCode=1 
AND ISNULL(ME.TerminationDate,'12/31/9999') > DATEADD(DAY,31,GetDate())
AND ME.RelationCode='1' 
AND ME.mapJobID = @intJobID 
AND MC.mapErrorCode IS NULL AND (carPayroll.[DeductionCode] IS NOT NULL OR SuppLifeDeductionCode IS NOT NULL)
AND MC.PlanID != 68791
AND MC.TerminationDate > '1/1/2016'





--NON-Supp Life


INSERT INTO DataIOGeneric
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,KeyField1
	,KeyField2
	,KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	,Field7
	,Field8
	,Field9
	,Field10
	,Field11
	,Field12
	,Field13
	,Field14
	,Field15
	,Field16
	,Field17
	,Field18
	,Field70
)

SELECT DISTINCT 
	 GetDate()
	,@intJobID
	,@intJobRunLogID
	,'0'
	,@intSystemID
	,@intClientID
	,'P02DED'
	,ME.MemberID
	,ME.MemberID
	,MC.BenefitID
	,RIGHT('000000' + MA.ClientKey,6)
	,RIGHT('0000' + ISNULL(carPayroll.DeductionCode,SuppLifeDeductionCode),4)
	,CASE 
WHEN MC.PlanID = '137704' THEN CAST(MC.PayPeriodCost1 AS VARCHAR)  
WHEN MC.PlanID = '137702' THEN CAST(MC.PayPeriodCost2 AS VARCHAR)
WHEN carPayroll.DeductionCode = '8903' THEN '0.00'
WHEN carPayroll.DeductionCode IN ('8162','8163') THEN CAST(MC.SubscriberCost AS VARCHAR)
WHEN carPayrollSupp.SuppLifeDeductionCode = '2161' AND MC.SubscriberCost <= '8.10' THEN CAST(MC.SubscriberCost AS VARCHAR)
WHEN carPayrollSupp.SuppLifeDeductionCode = '2161' AND MC.SubscriberCost > '8.10' THEN '8.10'
WHEN carPayrollSupp.SuppLifeDeductionCode = '8161' AND MC.SubscriberCost <= '8.10' THEN '0'
WHEN carPayrollSupp.SuppLifeDeductionCode = '8161' AND MC.SubscriberCost > '8.10' THEN CAST(MC.SubscriberCost-'8.10' AS VARCHAR)
ELSE CAST(MC.SubscriberCost AS VARCHAR)
END
	,CAST(MC.EmployerCost AS VARCHAR)

	,CASE 
WHEN DAY(ME.HireDate) = 1 THEN CONVERT(VARCHAR(10),ME.HireDate,101)
ELSE CONVERT(VARCHAR(10),DATEADD(DAY,-DAY(DATEADD(MONTH,1,ME.HireDate))+1,(DATEADD(MONTH,1,ME.HireDate))),101)
END
	,CONVERT(VARCHAR(10),DATEADD(DAY,-DAY(MC.CoverageEndDate),MC.CoverageEndDate),101)
	,CASE
WHEN MC.CoverageBeginDate >=MC.CoverageChangeDate THEN
        CASE 
        WHEN MC.CoverageBeginDate >= MC.CoverageCostChangeDate THEN
                CONVERT(VARCHAR(10),MC.CoverageBeginDate,101)
        ELSE
                CONVERT(VARCHAR(10),MC.CoverageCostChangeDate,101)
        END
WHEN MC.CoverageChangeDate >=MC.CoverageCostChangeDate THEN 
        CONVERT(VARCHAR(10),MC.CoverageChangeDate,101)
ELSE
        CONVERT(VARCHAR(10),MC.CoverageCostChangeDate,101)
END
	,CASE
WHEN MC.CoverageEndDate is NULL THEN CONVERT(VARCHAR(10),'12/31/9999',101)
ELSE
CONVERT(VARCHAR(10),MC.CoverageEndDate,101)
END
	,NULL
	,ME.NameFirst
	,ME.NameLast
	,LEFT(CBP.PlanName,100)
	,CASE
WHEN ME.PayCycleCode=635  THEN  'BW'
WHEN ME.PayCycleCode=541  THEN  'BW'
ELSE NULL
END
	,carPayroll.HealthInsCarrier
	,carPayroll.HealthInsPlan
	,carPayroll.HealthInsCoverage
	,carPayroll.HealthInsLevel
	,MC.PlanID
	,'Non-Supp-Life'
FROM	DataIOMember ME
LEFT JOIN DataIOMemberAdditionalInfo MA	
	ON	ME.MemberID	= MA.MemberID
	AND	ME.mapJobID	= MA.mapJobID
	AND MA.mapErrorCode IS NULL 
INNER JOIN DataIOMemberCoverage MC	
	ON	MC.MemberID	= ME.MemberID
	AND	MC.mapJobID	= ME.mapJobID
	AND MC.mapErrorCode IS NULL 
	AND MC.TerminationDate >= DATEADD(DAY,31,GetDate())
	AND MC.PendingCoverageFlag=0 
	AND (ISNULL(MC.SubscriberCost,'0.00') > '0.00' OR MC.PlanID IN (68758,68790,69111))
LEFT JOIN DataIOClientBenefitPlan CBP
	ON	MC.PlanID	= CBP.PlanID
	AND	MC.mapJobID	= CBP.mapJobID
INNER JOIN carNISDP02_2016 carPayroll
	ON	MC.PlanID	= carPayroll.PlanID
	AND	(MC.TierId= carPayroll.TierID OR carPayroll.TierID is null)
	AND	(MC.CoverageAmount1= carPayroll.CoverageAmount1 OR (carPayroll.CoverageAmount1 IS NULL AND carPayroll.SuppLifeLevel IS NULL ))
	AND (MA.TobaccoUserFlag= carPayroll.TobaccoUser OR carPayroll.TobaccoUser IS NULL)
	AND (DATEDIFF(Year,ME.BirthDate,Getdate()) >= carPayroll.AgeMin   or carPayroll.AgeMin IS NULL) 
	AND (DATEDIFF(Year,ME.BirthDate,Getdate()) <= carPayroll.AgeMAX   or carPayroll.AgeMAX IS NULL) 
	AND (ME.PayCycleCode= carPayroll.PayCycleCode OR carPayroll.PayCycleCode IS NULL)
	AND (carPayroll.TaxShelterPlanID IS NULL OR EXISTS (SELECT PlanId FROM DataIOMemberCoverage WHERE MemberId=MC.MemberId AND PlanID=carPayroll.TaxShelterPlanID and mapErrorCode IS NULL AND TerminationDate >= DATEADD(DAY,31,GetDate()) AND PendingCoverageFlag=0 AND mapJobId=@intJobID  ))
LEFT JOIN carNISDPayroll_SuppLife_2016 carPayrollSupp
	ON	carPayrollSupp.PlanID	= carPayroll.PlanID
	AND carPayrollSupp.mapJobID	= @intJobID
	AND	carPayrollSupp.TaxShelterPlanId=carPayroll.TaxShelterPlanId
	AND carPayroll.DeductionCode IS NULL
	AND	(MC.CoverageAmount1>= carPayrollSupp.CoverageAmount1Min OR carPayrollSupp.CoverageAmount1Min is null)
	AND	(MC.CoverageAmount1<= carPayrollSupp.CoverageAmount1Max OR carPayrollSupp.CoverageAmount1Max is null)
	AND EXISTS (SELECT PlanId FROM DataIOMemberCoverage WHERE MemberId=MC.MemberId AND PlanID=carPayrollSupp.AddLifePlanID and mapErrorCode IS NULL AND TerminationDate >= DATEADD(DAY,31,GetDate()) AND PendingCoverageFlag=0 AND mapJobId=@intJobID)
WHERE ME.EmploymentStatusCode=1 
AND ISNULL(ME.TerminationDate,'12/31/9999') > DATEADD(DAY,31,GetDate())
AND ME.RelationCode='1' 
AND ME.mapJobID = @intJobID 
AND MC.mapErrorCode IS NULL AND (carPayroll.[DeductionCode] IS NOT NULL OR SuppLifeDeductionCode IS NOT NULL)
AND MC.PlanID != 68791
AND MC.TerminationDate > '1/1/2016'



END

go
dba.stagetodbo
go
