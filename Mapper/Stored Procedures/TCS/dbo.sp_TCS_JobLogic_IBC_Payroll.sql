Create Procedure stage.sp_TCS_JobLogic_IBC_Payroll
	(
		@intClientID		as int,
		@intJobID		as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode		as int,
		@intAuditMode		as int,
		@intTrackChanges	as int
	)


As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for IBC Payroll feed
		
Inputs	:	ClientID
		JobID
		TestMode
		AuditMode
		TrackChanges
		
Returns	:	None

Authors	:	Richard Collins		14-Nov-2014

History	:	

Notes	:	New Feed QC #198005

*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)

Declare @varLogMsg				varchar(500)
Declare @vcRegValue				varchar(255)  
Declare @dteRunDate				DateTime

DECLARE @runDate                                DATETIME                                     
DECLARE @dtePayrollBeginDate                    DATETIME                                                        
DECLARE @dtePayrollEndDate                      DATETIME              

DECLARE @intDaysInJobPeriod                     as int = 7



/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 22025
	SET	@intJobID 		= 3695
	SET	@intJobRunLogID		= -1
	SET	@intTestMode 		= 1
	SET	@intAuditMode		= 0
	SET	@intTrackChanges	= 0
*/


Set @varSPName	= 'sp_TCS_JobLogic_IBC_Payroll'	


/******************************************************************                                                   
   Get JobRunLogID                                                    
 *******************************************************************/                                                    
 Set  @varLogMsg = 'Get JobRunLogID'                                                  
                                             
 Exec sp_mapGetDBRegValue @intClientID,                                                     
     @intJobID,                                                     
     'CurrentJobRunLogID',                                                    
     @vcRegValue OUTPUT                                                    
                                                            
 Set  @intJobRunLogID = @vcRegValue                                                    
                                                     
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                    

/******************************************************************  
  Get Job Run Date, 
*******************************************************************/  
EXEC sp_Util_BAS_PayPeriodDates @intClientID,
                                @intJobID,
                                @intDaysInJobPeriod,  --# of days in period
                                0,  -- do not update LastRunDate
                                @runDate OUTPUT,
                                @dtePayrollBeginDate OUTPUT, 
                                @dtePayrollEndDate OUTPUT
                                


SET @varLogMsg = 'Set Run Date'  
 
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/******************************************************************  
  Log Pay dates
*******************************************************************/  
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'  
  
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtePayrollEndDate, 120)  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************  
  Advice to Pay (Field 11) - Populated with DataIOClaimantInfo.DisabilityCertifyEndDate 
                             From Dynamic Mapping as Approved Date
  
  PayPeriodBegin = @dtePayrollBeginDate - Previous Saturday
  PayPeriodEnd   = @dtePayrollEndDate - Previous Sunday
  
  
  Field20 = Approved Through Date = DataIOClaimantInfo.DisabilityCertifyEndDate
  Field26 = Status either 'OPEN' or 'CLOSED' for the logic below:
  Field27 = Status Reason 
  
  " Advice to pay
  
  CASE 1    Approved through date = null/Blank then place N
  CASE 2    Approved through date is within or greater than payperiod and open status = Y
  CASE 3    Approved through date is less than payperiod and open status  = N
  CASE 4    Approved through date is less than payperiod and closed status  = Y
  CASE 5    Approved through date is less than payperiod and open status and Status reason is decision pending  = N
  
  CASE 6    Approved through date is within or greater than payperiod and closed status = Y
  -- ISD Logic for CASE 5 matches Case 3 so no coding will be done for Case 5
  
  PayPeriod = Previous Saturday - Sunday
  "

*******************************************************************/  

-- Case #1 Approved Date is null/blank

SET @varLogMsg = 'Field 11 - Advice to Pay - Approved Date is Null/Blank'  

UPDATE D
SET Field11 = 'N'
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
AND ISNULL(Field11,'') = ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


-- Case #2 Approved through date is within or greater than payperiod Status = 'OPEN'

SET @varLogMsg = 'Field 11 - Advice to Pay - Approved through date is within or greater than payperiod and open status'  

UPDATE D
SET Field11 = 'Y'
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
AND Field26 = 'OPEN'  -- Status
AND CAST(Field20 as Datetime) >= @dtePayrollBeginDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

-- Case #3 Approved through date is within or greater than payperiod Status = 'OPEN'

SET @varLogMsg = 'Field 11 - Advice to Pay - Approved through date is less than payperiod and open status '  

UPDATE D
SET Field11 = 'N'
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
AND Field26 = 'OPEN'  -- Status
AND CAST(Field20 as Datetime) < @dtePayrollBeginDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


-- Case #4 Approved through date is within or greater than payperiod Status = 'CLOSED'

SET @varLogMsg = 'Field 11 - Advice to Pay -  Approved through date is less than payperiod and closed status'  

UPDATE D
SET Field11 = 'Y'
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
AND Field26 = 'CLOSED'  -- Status
AND CAST(Field20 as Datetime) < @dtePayrollBeginDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

/*
-- Case #5 Approved through date is less than payperiod and open status and Status reason is decision pending

SET @varLogMsg = 'Field 11 - Advice to Pay -  Approved through date is less than payperiod and open status and Status reason is decision pending'  

UPDATE D
SET Field11 = 'Y'
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
AND Field26 = 'CLOSED'  -- Status
AND Field27 = 'Decision Pending' -- Status Reason
AND ISDATE(Field11) = 1
AND CAST(Field11 as Datetime) < @dtePayrollBeginDate  -- Approved Through Date is less than PayPeriod


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
*/

-- Case #6 Approved through date is within or greater than payperiod Status = 'CLOSED'

SET @varLogMsg = 'Field 11 - Advice to Pay - Approved through date is within or greater than payperiod and closed status'  

UPDATE D
SET Field11 = 'Y'
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
AND Field26 = 'CLOSED'  -- Status
AND CAST(Field20 as Datetime) >= @dtePayrollBeginDate


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************  
  Non Payable Begin Date (Field 12) 
  
  Field 12 
  Use MIN(DataIOClaimPaymentDetail.BeginDate)
  WHERE DataIOClaimPaymentDetail.ComponentCode = 'NPP'

*******************************************************************/  

--Build TMP table of all Claims on feed
SET @varLogMsg = 'Build TMP table of all Claims on feed'  

SELECT DISTINCT
  KeyField2 as ClaimID,
  ROW_NUMBER() OVER(order by KeyField2) as RowNumber 
INTO #t
FROM DataIOGenericBAS
WHERE mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


--Build TMP table of all Claims on feed with begin date minimum

SET @varLogMsg = 'Build TMP table of all Claims on feed with begin date minimum'  

SELECT  d.ClaimID, MIN(BeginDate) as MinBeginDate into #t2   
FROM DataIOClaimPaymentDetail d
 INNER JOIN #t t
   ON   d.ClaimID = t.ClaimID
 INNER JOIN DataIOGenericBAS b
   ON   b.KeyField2 = t.ClaimID
   AND  b.mapJobID = d.mapJobID
WHERE   d.mapJobID = @intJobID
AND     d.ComponentCode = 'npp'
GROUP BY
  d.ClaimID
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


--Update Field 12 Non Payable Period Begin Date

SET @varLogMsg = 'Update Field 12 Non Payable Period Begin Date'  

UPDATE b
SET  Field12 = CONVERT(VARCHAR,t2.MinBeginDate,101)
FROM DataIOClaimPaymentDetail d
  INNER JOIN #t2 t2
    ON   d.ClaimID = t2.ClaimID
  INNER JOIN DataIOGenericBAS b
    ON   b.KeyField2 = t2.ClaimID
    AND  b.mapJobID = d.mapJobID   
WHERE   d.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  




/******************************************************************  
  Non Payable End Date (Field 13) 
  
  Field 13 
  Use MAX(DataIOClaimPaymentDetail.EndDate)
  WHERE DataIOClaimPaymentDetail.ComponentCode = 'NPP'

*******************************************************************/  


--Build TMP table of all Claims on feed with end date maximum

SET @varLogMsg = 'Build TMP table of all Claims on feed with end date maximum'  

SELECT  d.ClaimID, MAX(EndDate) as MaxEndDate into #t3
FROM DataIOClaimPaymentDetail d
 INNER JOIN #t t
   ON   d.ClaimID = t.ClaimID
 INNER JOIN DataIOGenericBAS b
   ON   b.KeyField2 = t.ClaimID
   AND  b.mapJobID = d.mapJobID
WHERE   d.mapJobID = @intJobID
AND     d.ComponentCode = 'npp'
GROUP BY
  d.ClaimID
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


--Update Field 13 Non Payable Period End Date

SET @varLogMsg = 'Update Field 13 Non Payable Period End Date'  

UPDATE b
SET  Field13 = CONVERT(VARCHAR,t3.MaxEndDate,101)
FROM DataIOClaimPaymentDetail d
  INNER JOIN #t3 t3
    ON   d.ClaimID = t3.ClaimID
  INNER JOIN DataIOGenericBAS b
    ON   b.KeyField2 = t3.ClaimID
    AND  b.mapJobID = d.mapJobID   
WHERE   d.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  







/******************************************************************  
  Tier 1 and Tier 2 Logic
  
  Field14 = Tier 1 Begin Date
  Field15 = Tier 1 End Date
  Field16 = Tier 1 Percent
  
  Field17 = Tier 2 Begin Date
  Field18 = Tier 2 End Date
  Field19 = Tier 2 Percent
  
*******************************************************************/  

--Build TEMP Table combining all ComponentPayee and ComponentPayeeHst

SET @varLogMsg = 'Tier Logic - Build TEMP Table combining all ComponentPayee and ComponentPayeeHst' 

SELECT * into #tClaims
FROM
(
  SELECT Distinct ClaimID,
                  BeginDate,
                  EndDate,
                  AdviceToPayServiceBenefitPercent,
                  'cp' as RecordType 
  FROM DataIOComponentPayee cp
  WHERE cp.mapJobID = @intJobID
  AND cp.ComponentCode in ('BB','RBB','PBB')
  AND cp.ServiceTypeCode like 'AT%'

  UNION ALL

  SELECT Distinct ClaimID,
                  BeginDate,
                  EndDate,
                  AdviceToPayServiceBenefitPercent,
                  'cph' as RecordType 
  FROM DataIOComponentPayeeHst cph
  WHERE cph.mapJobID = @intJobID
  AND cph.ComponentCode in ('BB','RBB','PBB')
  AND cph.ServiceTypeCode like 'AT%'
) a

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


--Build TEMP Table holding all Tier fields

CREATE TABLE #Tier
(
  ClaimID int,
  Tier1BeginDate datetime,
  Tier1EndDate datetime,
  Tier1Percent decimal(18,4),
  Tier2BeginDate datetime,
  Tier2EndDate datetime,
  Tier2Percent decimal(18,4)
)

--Populate Tier Temp Table with claims

SET @varLogMsg = 'Tier Logic - Populate Tier Temp Table with claims' 

INSERT INTO #Tier (ClaimID)
SELECT DISTINCT ClaimID
FROM #tClaims

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************  
    Tier 1 Logic
*******************************************************************/  

SET @varLogMsg = 'Tier Logic - Load temp table with Tier 1 Begin Date, End Date and Percent' 


SELECT Distinct ClaimID, BeginDate, EndDate,AdviceToPayServiceBenefitPercent into #t4 FROM
(
  SELECT ClaimID, BeginDate, EndDate,AdviceToPayServiceBenefitPercent, DENSE_RANK() OVER(ORDER BY AdviceToPayServiceBenefitPercent desc) as dr
  FROM #tClaims
 ) x 
WHERE DR = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


SET @varLogMsg = 'Tier Logic - Update Tier temp table with Tier 1 Begin Date and End Date and Percent' 

UPDATE t
SET Tier1BeginDate = t4.BeginDate,
    Tier1EndDate = t4.EndDate,
    Tier1Percent = t4.AdviceToPayServiceBenefitPercent
FROM #t4 t4
 INNER JOIN #Tier t
   ON t.ClaimID = t4.ClaimID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************  
    Tier 2 Logic
*******************************************************************/ 

SET @varLogMsg = 'Tier Logic - Load temp table with Tier 2 Begin Date, End Date and Percent' 


SELECT Distinct ClaimID, BeginDate, EndDate,AdviceToPayServiceBenefitPercent into #t5 FROM
(
  SELECT ClaimID, BeginDate, EndDate,AdviceToPayServiceBenefitPercent, DENSE_RANK() OVER(ORDER BY AdviceToPayServiceBenefitPercent ASC) as dr
  FROM #tClaims
) x 
WHERE DR = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


SET @varLogMsg = 'Tier Logic - Update Tier temp table with Tier 2 Begin Date and End Date and Percent' 

UPDATE t
SET Tier2BeginDate = t5.BeginDate,
    Tier2EndDate = t5.EndDate,
    Tier2Percent = t5.AdviceToPayServiceBenefitPercent
FROM #t5 t5
 INNER JOIN #Tier t
   ON t.ClaimID = t5.ClaimID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  





/******************************************************************  
    Update all Tier fields in DataIOGenericBAS
*******************************************************************/  
SET @varLogMsg = 'Tier Logic - Update all Tier fields in DataIOGenericBAS' 

UPDATE b
SET Field14  = CONVERT(varchar,t.Tier1BeginDate,101),
    Field15  = CONVERT(varchar,t.Tier1EndDate,101),
    Field16  = CAST(t.Tier1Percent as decimal(18,0)),
    Field17  = CONVERT(varchar,t.Tier2BeginDate,101),
    Field18  = CONVERT(varchar,t.Tier2EndDate,101),
    Field19  = CAST(t.Tier2Percent as decimal(18,1))
FROM DataIOGenericBAS b
  INNER JOIN #Tier t
    ON t.ClaimID = b.KeyField2
WHERE b.mapJobID =  @intJobID

 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  




DROP TABLE #t
DROP TABLE #t2
DROP TABLE #t3
DROP TABLE #t4
DROP TABLE #t5

DROP TABLE #Tier


--Update Last Run Date Registry Key 
SET @varLogMsg = 'Update Last Run Date Registry Key PayrollEndDate = ' + CONVERT(VARCHAR,@dtePayrollEndDate,101)

EXEC sp_Util_BAS_UpdateLastRunDate @intClientID, @intJobID, @dtePayrollEndDate

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/******************************************************************  
  Common Record Mapping - Job Run and Reporting Dates  
*******************************************************************/  
  
SET @varLogMsg = 'Set Job Run and Payroll dates to Fields 40,41,42'  
  
UPDATE D  
SET Field40 = CONVERT(VARCHAR, CONVERT(DATE, @runDate)),  
 Field41 = CONVERT(VARCHAR, CONVERT(DATE, @dtePayrollBeginDate)),  
 Field42 = CONVERT(VARCHAR, CONVERT(DATE, @dtePayrollEndDate))  
FROM DataIOGenericBAS D  
WHERE D.mapJobID = @intJobID

  
SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  


/*************************************************************************                                                              
 	Update LastRunDate Registry Key
*************************************************************************/ 
EXEC sp_Util_BAS_UpdateLastRunDate @intClientID, @intJobID, @dtePayrollEndDate


RETURN

ErrorHandler:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	Select @varMessage = 
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RaisError(@varMessage, 16, 1)

	Return

End

go
dba.stagetodbo
go
