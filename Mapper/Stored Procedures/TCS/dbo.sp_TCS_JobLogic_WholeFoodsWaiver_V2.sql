

CREATE PROCEDURE stage.sp_TCS_JobLogic_WholeFoodsWaiver_V2
(
	@intClientID		as int,
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)
AS

/******************************************************************
Purpose : This Proc will run job-specific logic for the Whole Foods Waiver file

Inputs  :	@intClientID
			@intJobID
			@intSystemID
			@intJobRunLogID
			@intTestMode
			@intAuditMode
			@intTrackChanges

Returns :   None

Authors :	Larry Huse 6/6/18 - TASK0245227

History:	
Notes:
    
--EXEC DBA.StageToDbo
*******************************************************************/

DECLARE @varMessage VARCHAR(255)
DECLARE @varSPName VARCHAR(100)

DECLARE @varLogMsg  VARCHAR(500)
               
--------------------------------------------------------------------------------------------      
--QC:196010               
Declare @RunDate   DateTime        
DECLARE @vcRegValue   varchar(255)      
--------------------------------------------------------------------------------------------  

DECLARE @dteCurrentDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intSystemID int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 22027
 SET  @intJobID    = 1472
 SET  @intSystemID  = 3
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY

SET DATEFORMAT MDY

SET @varSPName = object_name(@@procid)
      
--------------------------------------------------------------------------------------------       
--QC:196010 - added logic to handle setting JobRunDate in the Job Registery          
/******************************************************************        
 Set Prior Weekly Pay Period Dates -> Previous Friday - Thurday      
*******************************************************************/         
Set @varLogMsg = 'Get Pay Period Dates.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'JobRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  -- End Date set to Previous Thursday      
/*
   SET @dtePayrollEndDate = dbo.mapGetBusinessDate(10,101)          
  SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)                  
  SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'      
*/
  SET @dtePayrollBeginDate =  dbo.mapGetBusinessDate(10,101)                 
   SET @dtePayrollEndDate = DATEADD(day,6,@dtePayrollBeginDate)          
  SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'      

 End        
Else        
 Begin        
  Set @runDate = Convert (DateTime, @vcRegValue)      
        
  -- End Date set to Previous Thursday      
  SET @dtePayrollEndDate = CONVERT(      
  VARCHAR(10),      
  (Select CASE       
   WHEN DATEPART(dw,@RunDate) >=6 THEN              
    DATEADD(day,5-DATEPART(dw,@RunDate),@RunDate)              
   ELSE              
    DATEADD(day,5-DATEPART(dw,@RunDate)-7,@RunDate)      
   END),      
  101)       
           
  SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)                  
  SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'      
 End        
        
Set @vcRegValue = Null        
      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
SET @varLogMsg = 'BeginDate: ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 20)      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
SET @varLogMsg = 'EndDate: ' + CONVERT(VARCHAR, @dtePayrollEndDate, 20)      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           

/******************************************************************
Create TCS Demo List
*******************************************************************/
Set @varLogMsg = 'Create TCS Demo List'

Select Distinct EmployeeID, TaxpayerID  
into #TmpTCSEmployees
from tcsIndividualInfo
Where	mapjobid = @intJobID

Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    

/******************************************************************
FCOM payments should NOT be included for this report.
*******************************************************************/

Set @varLogMsg = 'FCOM payments should NOT be included'

SELECT DISTINCT CP.mapJobID, CP.ClaimID, CP.ClaimPaymentID, CP.PaymentPeriodBeginDate, CP.PaymentPeriodEndDate
 
INTO #t_CP
 
FROM basClaimPayment CP 
Inner Join BASClaimPaymentStatus PS 
   On  CP.ClaimID = PS.ClaimID 
   and CP.ClaimPaymentID = PS.ClaimPaymentID 
   and CP.mapJobID = PS.mapJobID 
Inner Join basClaimPaymentDetail PD 
   On  CP.ClaimID = PD.ClaimID 
   and CP.ClaimPaymentID = PD.ClaimPaymentID 
   and CP.mapJobID = PD.mapJobID 
   and PD.ComponentCode <> 'NPP' 
WHERE 
	CP.mapJobID = @intJobID
	AND PS.ClaimPaymentStatusCode Not in ('Fcom') 
	AND Cast(PS.BeginRowDate as Date)  <= @dtePayrollEndDate AND Cast(PS.EndRowDate as Date) >= @dtePayrollEndDate   

Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     

/******************************************************************
  Detail Record Mapping
*******************************************************************/

SET @varLogMsg = 'Detail Record Mapping';

--Create temp tables to store data
SELECT DISTINCT
	LTD.ClaimID,
	REPLACE(MEM.SSN,'-','') as SSN,
	right(replicate('0',9) + RTrim(EMP.EmployeeID),9) as EmployeeID,
	ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as BenefitBeginDate,
	CASE 
		WHEN (MAX(CP.PaymentPeriodEndDate) > @dtePayrollEndDate) OR MAX(CP.PaymentPeriodEndDate) IS NULL OR CS.ClaimStatusEventCode='OP' THEN '00000000' 
		ELSE REPLACE(CONVERT(varchar(10), MAX(CP.PaymentPeriodEndDate), 110),'-','') 
	END as BenefitEndDate,
	RTRIM(MEM.NameLast) + ', ' + RTRIM(MEM.NameFirst) + ' ' + RTRIM(MEM.NameMiddle) as EmployeeName,
	replace(convert(varchar(10),MAX(LTD.PlanMaximumDurationDate),110),'-','') as MaxLTDDurationDate,
	convert(varchar(20),case

		When CS.ClaimStatusTypeCode = 'ADVPAY'        
			And CS.ClaimStatusEffectiveDate > @dtePayrollBeginDate Then 'Open'   
		when CS.ClaimStatusEventCode = 'CL'
			then 'Closed'
		when CS.ClaimStatusEventCode = 'OP'
			then 'Open'
	end) as ClaimStatus
INTO #LTDClaims
FROM DataIOLTDClaimCoverage LTD
	INNER JOIN DataIOClaimStatus CS
		ON LTD.ClaimID = CS.ClaimID
		AND LTD.mapJobID = CS.mapJobID
		and CS.ClaimStatusTypeCode  != 'DENIAL'
	--LEFT JOIN DataIOClaimPayment CP
	--	ON LTD.ClaimID = CP.ClaimID
	--	AND LTD.mapJobID = CP.mapJobID
	
	LEFT JOIN #t_CP CP
		ON LTD.ClaimID = CP.ClaimID
		AND LTD.mapJobID = CP.mapJobID

	INNER JOIN DataIOMember MEM
		ON LTD.MemberID = MEM.MemberID 
		AND LTD.mapJobID = MEM.mapJobID                    
LEFT JOIN #TmpTCSEmployees Emp                    
   ON  Emp.EmployeeID = REPLACE(MEM.SSN,'-','') 

WHERE LTD.mapJobID = @intJobID 
	AND LTD.mapErrorCode IS NULL
GROUP BY LTD.ClaimID,MEM.SSN, LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate, MEM.NameLast, MEM.NameFirst, MEM.NameMiddle, CS.ClaimStatusEventCode, CS.ClaimStatusTypeCode,EMP.EmployeeID,CS.ClaimStatusEffectiveDate

--------------------------------------------------------------------            
-- #NonPayablePeriods   QC:195293   
-- updated code to stop duplicates being created in temp table NonPayablePeriods      
--------------------------------------------------------------------            
  -- Step1:             
  -- Select Data From DataIOClaimPaymentDetail             
  -- to use in #NonPayablePeriods            
  --------------------------------------------------------------------            
  SELECT DISTINCT              
  CPD.ClaimId,              
  CPD.BeginDate,              
  CPD.EndDate             
  Into #Temp            
  FROM DataIOClaimPaymentDetail CPD              
  INNER JOIN #LTDClaims LTD               
  ON LTD.ClaimId = CPD.ClaimID              
  WHERE CPD.mapJobID = @intJobID               
  AND CPD.BeginDate <=@dtePayrollEndDate  
  --------------------------------------------------------------------            
  -- Step2:             
  -- ADD RowNumber and TotalNumberRows            
  -- Store results INTO #NonPayablePeriods             
  --------------------------------------------------------------------            
  Select ClaimId,BeginDate,EndDate,            
  ROW_NUMBER() OVER (PARTITION BY ClaimId order by BeginDate ASC) AS RowNumber,            
  (SELECT COUNT(ClaimID) FROM #Temp WHERE ClaimID=TMP.ClaimID) AS TotalNumberRows              
  INTO #NonPayablePeriods             
  From #Temp TMP Order by BeginDate, ClaimID            
            
  DROP TABLE #Temp             
/*******************************************************************/            

--Insert the Data into the DATAIOGeneric Table
INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
 Field1,
 Field3,
 Field4,
 Field5,
 Field7,
 Field8,
 Field9
)
SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimId,				-- KeyField2
 LTD.BenefitBeginDate,		-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),	-- Field4
 LTD.BenefitEndDate,			-- Field5
 LTD.MaxLTDDurationDate, -- Field7
 LTD.ClaimStatus, -- Field8
 'N' -- Field9
FROM
 #LTDClaims LTD
WHERE
 NOT Exists (SELECT TOP 1 * FROM #NonPayablePeriods NPP WHERE  NPP.ClaimID = LTD.ClaimID)

UNION

SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimID,				-- KeyField2
 LTD.BenefitBeginDate,		-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),			-- Field4
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-',''),	-- Field5
 LTD.MaxLTDDurationDate, -- Field7
	
 /* LTD.ClaimStatus, -- Field8 */
 case	When REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','') = '00000000' 
		Then LTD.ClaimStatus Else 'Closed' End, -- Field8

 'N' -- Field9
FROM
 #NonPayablePeriods NPP
INNER JOIN
 #LTDClaims LTD
ON
 LTD.ClaimId = NPP.ClaimID
WHERE
 NPP.RowNumber=1

UNION

SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimID,				-- KeyField2
 DATEADD(day,1,NPP.EndDate),-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 REPLACE(CONVERT(varchar(10), DATEADD(day,1,NPP.EndDate), 110),'-',''),		-- Field4
 LTD.BenefitEndDate,			-- Field5
 LTD.MaxLTDDurationDate, -- Field7
 LTD.ClaimStatus, -- Field8
  'N' -- Field9

FROM
 #NonPayablePeriods NPP
INNER JOIN
 #LTDClaims LTD
ON
 LTD.ClaimId = NPP.ClaimID
WHERE
 NPP.RowNumber=NPP.TotalNumberRows  AND DATEADD(day,1,NPP.EndDate) <=@dtePayrollEndDate

UNION

SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimID,				-- KeyField2
(SELECT  DATEADD(day,1,EndDate) FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID),	-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 (SELECT  REPLACE(CONVERT(varchar(10), DATEADD(day,1,EndDate), 110),'-','') FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID),	-- Field4
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-',''),	-- Field5
 LTD.MaxLTDDurationDate, -- Field7

  /*LTD.ClaimStatus, -- Field8*/ 
 case	When REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','') = '00000000' 
		Then LTD.ClaimStatus Else 'Closed' End, -- Field8

 'N' -- Field9

FROM
 #NonPayablePeriods NPP
INNER JOIN
 #LTDClaims LTD
ON
 LTD.ClaimId = NPP.ClaimID
WHERE
 NPP.RowNumber <>1  AND DATEADD(day,1,(SELECT  DATEADD(day,1,EndDate) FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID)) <=@dtePayrollEndDate

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

DROP TABLE #LTDClaims
DROP TABLE #NonPayablePeriods

END TRY

BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = object_name(@@procid)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH

go
dba.stagetodbo
go
