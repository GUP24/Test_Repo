CREATE PROCEDURE [STAGE].[sp_JobLogic_Kindred_NewClaims_232]  
(  
 @intClientID  as int,  
 @intJobID  as int,  
 @intSystemID  as int,  
 @intJobRunLogID  as int,  
 @intTestMode  as int,  
 @intAuditMode  as int,  
 @intTrackChanges as int  
)  
  
AS  
  
/******************************************************************  
Purpose :  
  
Returns : None  
  
Authors : Richard W Collins  04-June-2014  
   QC #192679  
     
History : P Killalea		 26-September-2014  
			Added logic to insert value for Keyfields 1 and 2 for the Trailer
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
DECLARE @varStoredProc varchar(200)  
DECLARE @varLogMsg  varchar(500)  
DECLARE @vcRegValue  VARCHAR(255)  
  
  
  
BEGIN TRY  
  
 SELECT @varSPName = OBJECT_NAME(@@PROCID)
  
/******************************************************************  
  
 Break out each payment period with more than 7 days   
 into seperate records having equally split payment amounts  
   
 KeyField3 = ClaimPaymentID  
   
 Field3 = net total Claim payment amount  
   
 Field20 = number of days in a payment period  
 Field21  = Payment Period Begin Date  
 Field22  = Payment Period End Date  
   
*******************************************************************/  
  
-- Create temp table to hold Payments with more than 7 days in period  
-- OR payments periods with days that fall outside the Thurs through Friday payperiods  
  
CREATE TABLE #tmpPayments  
(  
 RecordID int identity(1,1),  
 ClaimPaymentID int,  
 MemberID varchar(255),  
 ClaimID varchar(255),  
 ClaimantCustomerID varchar(255),  
 SSN varchar(255),  
 PaymentPeriodAmount decimal(20,5),  
 PaymentPeriodDays int,  
 PaymentPeriodStartDate datetime,  
 PaymentPeriodEndDate datetime,  
  
)  
  
-- Create temp table to hold Payments with more than 7 days in period  
  
CREATE TABLE #tmpCalcPayments  
(  
 RecordID int identity(1,1),  
 ClaimPaymentID int,  
 PaymentPeriodAmount decimal(20,5),  
 PaymentPeriodDays int,  
 PaymentPeriodStartDate datetime,  
 PaymentPeriodEndDate datetime,  
  
 PaymentPeriodCalcAmount decimal(20,5),  
 PaymentPeriodCalcStartDate datetime,  
 PaymentPeriodCalcEndDate datetime,  
 PaymentPartialYN varchar(5),  
 PaymentPartialDays int,  
 PaymentPeriodNo int,  
 PaymentPeriodCalcRemainder decimal(20,5)  
)  
  
  
  
SET @varLogMsg = 'Load all payments with more than 7 days into tmp table'  
  
INSERT INTO #tmpPayments  
(  
 ClaimPaymentID,  
 MemberID,  
 ClaimID,  
 ClaimantCustomerID,   
 SSN,  
 PaymentPeriodAmount,  
 PaymentPeriodDays,  
 PaymentPeriodStartDate,  
 PaymentPeriodEndDate  
   
)  
SELECT DISTINCT   
 CAST(Field19 as int),   --ClaimPaymentID  
 Keyfield1,    --MemberID  
 Keyfield2,    --ClaimID  
 Field1,     --ClaimantCustomerID  
 Field2,     --SSN  
 CAST(Field3 as decimal(20,5)),   --PaymentPeriodAmount  
 CAST(Field20 as int),    --PaymentPeriodDays  
 CAST(Field21 as datetime),   --PaymentPeriodStartDate  
 CAST(Field22 as datetime)  --PaymentPeriodEndDate  
FROM DataIOGenericBAS_232  
WHERE mapjobid = @intJobID  
AND CAST(ISNULL(Field20,0) as int) > 7  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
SET @varLogMsg = 'Load all payments with 7 days or less that have a range crossing over a Friday'  
  
INSERT INTO #tmpPayments  
(  
 ClaimPaymentID,  
 MemberID,  
 ClaimID,  
 ClaimantCustomerID,   
 SSN,  
 PaymentPeriodAmount,  
 PaymentPeriodDays,  
 PaymentPeriodStartDate,  
 PaymentPeriodEndDate  
   
)  
SELECT DISTINCT   
 CAST(Field19 as int),   --ClaimPaymentID  
 Keyfield1,    --MemberID  
 Keyfield2,    --ClaimID  
 Field1,     --ClaimantCustomerID  
 Field2,     --SSN  
 CAST(Field3 as decimal(20,5)),   --PaymentPeriodAmount  
 CAST(Field20 as int),    --PaymentPeriodDays  
 CAST(Field21 as datetime),   --PaymentPeriodStartDate  
 CAST(Field22 as datetime)  --PaymentPeriodEndDate  
FROM DataIOGenericBAS_232  
WHERE mapjobid = @intJobID  
AND CAST(ISNULL(Field20,0) as int) <= 7  
-- Check Date Range to see if it crossed over a Friday (Tues to Sat for example)  
-- Use fn_get_DayOfTheWeek to get date starting the week as Friday = 1  
-- if the difference between start and end dates is greated than 0 we have a range  
-- that crossed over a Friday  
AND dbo.fn_get_DayOfTheWeek( DATEPART(weekday,CAST(Field21 as datetime)),6) - dbo.fn_get_DayOfTheWeek( DATEPART(weekday,CAST(Field22 as datetime)),6) > 0  
  
/******************************************************************  
  
BEGIN MAIN LOOPING SEQUENCE FOR Multiple Payment Records per Period  
    
*******************************************************************/  
  
  
DECLARE @intTotalRecords int  
DECLARE @intCurRecord int = 0  
  
--DECLARE @intFullPeriodCount as int  
--DECLARE @intPartialPeriodDays as int  
DECLARE @intPaymentID as int  
DECLARE @intPeriodDays as int  
  
DECLARE @dcFullPaymentAmt as decimal(25,10)  
DECLARE @dcCalcPaymentPerDay as decimal(25,10)  
DECLARE @dcCalcPaymentAmt as decimal(25,10)  
DECLARE @dcCalcPaymentAmtRemaining as decimal(25,10)  
  
DECLARE @dtePeriodBeginDate as datetime  
DECLARE @dtePeriodEndDate as datetime  
DECLARE @dteCalcPeriodBeginDate as datetime  
DECLARE @dteCalcPeriodEndDate as datetime  
DECLARE @intCurPeriod as int  
--DECLARE @dteCurPeriodBeginDate as datetime  
--DECLARE @dteCurPeriodEndDate as datetime  
DECLARE @intDayOfTheWeek as int  
DECLARE @intPeriodDaysRemaining as int  
DECLARE @intPeriodDaysOffsetFromThurs as int  
DECLARE @intPayPeriodDayValue as int = 5  -- THURSDAY  
DECLARE @intSQLDOTW as int  
DECLARE @intDaysToWriteToTMP as int  
DECLARE @intDaysToAddToEndDate as int  
--DECLARE @bitLastPeriod as bit  
DECLARE @intParialPeriod as int  
  
-- Determine Count of all Multiple Payment Period Records in #tmpPayments  
SELECT @intTotalRecords = COUNT(*)  
FROM #tmpPayments  
  
-- Loop through all PaymentIDs with multiple periods and load #  
SET @varLogMsg = 'Load all payments with more than 7 days into #tmpCalcPayments table'  
  
--TURN OFF LOOP FOR TESTING  
--SET @intCurRecord =  @intTotalRecords + 1  
  
WHILE(@intCurRecord < @intTotalRecords)  
BEGIN  
  
  SELECT @intCurRecord = @intCurRecord + 1  
  
  -- Determine PaymentID, # of Full periods (7 days) and # of days in partial period (remainder of PaymentPeriodDays by 7)  
  SELECT @intPaymentID = t.ClaimPaymentID,  
    @dcFullPaymentAmt = t.PaymentPeriodAmount,  
    @intPeriodDays = t.PaymentPeriodDays,  
    @dtePeriodBeginDate = t.PaymentPeriodStartDate,  
    @dtePeriodEndDate = t.PaymentPeriodEndDate  
         --@intFullPeriodCount = CAST((t.PaymentPeriodDays / 7) as int),  
    --@intPartialPeriodDays = CAST((t.PaymentPeriodDays % 7) as int)  
  FROM #tmpPayments t  
  WHERE t.RecordID = @intCurRecord  
    
  -- BEGIN PERIOD LOOP INIT SECTION  
    
    
  -- Use @intPeriodDaysRemaining to hold the count of days remaining to build payment periods  
  SET @intPeriodDaysRemaining = @intPeriodDays  
    
  -- Determine rate per day for payments based on Net Full Payment Amount  
  SELECT @dcCalcPaymentPerDay = @dcFullPaymentAmt / CAST(@intPeriodDays as decimal(25,10))  
  SELECT @dcCalcPaymentAmtRemaining = @dcFullPaymentAmt  
        
  SET @intCurPeriod = 0  
  SET @intParialPeriod = -1  
    
  SET @dteCalcPeriodBeginDate = @dtePeriodBeginDate  
  SET @dteCalcPeriodEndDate = NULL  
  
  /****************************************************************  
      
    BEGIN SUBLOOP INTO Periods Days remaining and write all payment   
    records until all days are written to #tmpCalcPayments  
      
  ****************************************************************/  
    
  -- END PERIOD LOOP INIT SECTION  
  WHILE(@intPeriodDaysRemaining > 0)  
  BEGIN  
    
    
    --SECTION 1  
    SELECT @intSQLDOTW = DATEPART(WEEKDAY,@dteCalcPeriodBeginDate)    
      
    -- RETURN DAY OF THE WEEK WITH FRIDAY AS DAY 1 and THURS as Day 7  
    SELECT @intDayOfTheWeek = dbo.fn_get_DayOfTheWeek(@intSQLDOTW,6)  
      
    IF((@intPeriodDaysRemaining - 7) >= 0)  
    BEGIN  
      SET @intDaysToWriteToTMP = 7  
    --  SET @bitLastPeriod = 0  
    END  
    ELSE  
    BEGIN  
      SET @intDaysToWriteToTMP = @intPeriodDaysRemaining  
    --  SET @bitLastPeriod = 1  
    END  
  
    -- Calculate Payment amt   
    SET @dcCalcPaymentAmt = @dcCalcPaymentPerDay * @intDaysToWriteToTMP  
  
      
      
    -- END Section 1  
      
      
      
    IF(@intDayOfTheWeek != 1)  
    BEGIN  
      
    -- SECTION 2   
      
      -- FLAG that we have a Partial Period  
      IF(@intParialPeriod = 0)  
      BEGIN  
        SET @intParialPeriod = @intCurPeriod  
      END  
      -- (7 - @intDaysToWriteToTMP)  
      -- equals Days to ADD to CalcPeriodPeriodBeginDate for next CalcPeriodEndDate  
        
      SET @intDaysToAddToEndDate = (7 - @intDayOfTheWeek)  
        
      -- Calculate Payment amt for partial week  
      SET @dcCalcPaymentAmt = @dcCalcPaymentPerDay * (@intDaysToAddToEndDate + 1)  
        
      SELECT @dteCalcPeriodEndDate = DATEADD(dd,@intDaysToAddToEndDate,@dteCalcPeriodBeginDate)  
        
      -- WRITE TO #tmpCalcPayments  
      SET @dcCalcPaymentAmtRemaining = @dcCalcPaymentAmtRemaining - @dcCalcPaymentAmt     
  
      -- Insert Partial Payment week for last multiweek row  
   
      INSERT INTO #tmpCalcPayments  
      (  
        ClaimPaymentID,  
        PaymentPeriodAmount,  
        PaymentPeriodDays,  
        PaymentPeriodStartDate,  
        PaymentPeriodEndDate,  
        PaymentPeriodCalcAmount,  
        PaymentPeriodCalcStartDate,  
        PaymentPeriodCalcEndDate,  
        PaymentPartialYN,  
        PaymentPartialDays,  
        PaymentPeriodNo,  
        PaymentPeriodCalcRemainder  
      )  
      SELECT  
        @intPaymentID,  
        @dcFullPaymentAmt,  
        @intPeriodDays,  
        @dtePeriodBeginDate,  
        @dtePeriodEndDate,  
        @dcCalcPaymentAmt,  
        @dteCalcPeriodBeginDate,  
        @dteCalcPeriodEndDate,  
        'Y',  
        @intDaysToAddToEndDate+1,      
        @intCurPeriod,  
        @dcCalcPaymentAmtRemaining  
           
  
        
      -- Account for any remaining days in intPeriodDaysRemaining  
      SET @intPeriodDaysRemaining =  @intPeriodDaysRemaining - @intDaysToAddToEndDate - 1  
        
   
    -- END Section 2  
        
        
    END  --IF(@intDayOfTheWeek != 1)  
    ELSE  
    BEGIN  
      
      
    --SECTION 3  
  
      --  WRITE PERIOD FOR @intDaysToWriteToTMP length  
      SELECT @dteCalcPeriodEndDate = DATEADD(dd,@intDaysToWriteToTMP-1,@dteCalcPeriodBeginDate)  
      
      -- WRITE TO #tmpCalcPayments  
      SET @dcCalcPaymentAmtRemaining = @dcCalcPaymentAmtRemaining - @dcCalcPaymentAmt     
        
      -- Insert Partial Payment week for last multiweek row  
      INSERT INTO #tmpCalcPayments  
      (  
        ClaimPaymentID,  
        PaymentPeriodAmount,  
        PaymentPeriodDays,  
        PaymentPeriodStartDate,  
        PaymentPeriodEndDate,  
        PaymentPeriodCalcAmount,  
        PaymentPeriodCalcStartDate,  
        PaymentPeriodCalcEndDate,  
        PaymentPartialYN,  
        PaymentPartialDays,  
        PaymentPeriodNo,  
        PaymentPeriodCalcRemainder  
      )  
      SELECT  
        @intPaymentID,  
        @dcFullPaymentAmt,  
        @intPeriodDays,  
        @dtePeriodBeginDate,  
        @dtePeriodEndDate,  
        @dcCalcPaymentAmt,  
        @dteCalcPeriodBeginDate,  
        @dteCalcPeriodEndDate,  
        CASE WHEN @intDaysToWriteToTMP = 7 THEN 'N' ELSE 'Y' END,  
        @intDaysToWriteToTMP,      
        @intCurPeriod,  
        @dcCalcPaymentAmtRemaining  
      
      -- Account for any remaining days in intPeriodDaysRemaining  
      SET @intPeriodDaysRemaining = @intPeriodDaysRemaining - @intDaysToWriteToTMP      
      
  
    END -- ELSE IF(@intDayOfTheWeek = 1)  
      
      
    -- Move next begin date up one day  
    SET @dteCalcPeriodBeginDate = DATEADD(dd,1,@dteCalcPeriodEndDate)      
  
    -- Move to next period  
    SET @intCurPeriod = @intCurPeriod + 1  
      
      
  END --  WHILE(@intPeriodDaysRemaining >= 0)  
   
    
    
END -- WHILE(@intCurRecord < @intTotalRecords)  
  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
/******************************************************************  
  
END MAIN LOOPING SEQUENCE FOR Multiple Payment Records per Period  
    
*******************************************************************/  
  
  
  
SET @varLogMsg = 'Set mapErrorCode = 1 for payments of greater than 7 days'  
  
UPDATE DIO  
SET mapErrorCode = '1'  
FROM DataIOGenericBAS_232 DIO  
WHERE mapjobid = @intJobID  
AND CAST(ISNULL(Field20,0) as int) > 7  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
  
SET @varLogMsg = 'Set mapErrorCode = 2 for payments of <= 7 days crossing over Fridays'  
  
UPDATE DIO  
SET mapErrorCode = '2'  
FROM DataIOGenericBAS_232 DIO  
WHERE mapjobid = @intJobID  
AND CAST(ISNULL(Field20,0) as int) <= 7  
-- Check Date Range to see if it crossed over a Friday (Tues to Sat for example)  
-- Use fn_get_DayOfTheWeek to get date starting the week as Friday = 1  
-- if the difference between start and end dates is greated than 0 we have a range  
-- that crossed over a Friday  
AND dbo.fn_get_DayOfTheWeek( DATEPART(weekday,CAST(Field21 as datetime)),6) - dbo.fn_get_DayOfTheWeek( DATEPART(weekday,CAST(Field22 as datetime)),6) > 0  
  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
  
  
  
SET @varLogMsg = 'INSERT Multiple Payment Period Records into DataIOGenericBAS_232 from #tmpCalcPayments '  
  
INSERT INTO DataIOGenericBAS_232  
(  
 [mapDataChangeDate],   
 [mapJobID],   
 [mapJobRunLogID],   
 [mapDirectionFlag],   
 [mapSystemID],   
 [mapClientID],   
 [mapRecordType],   --'D2'  
 [KeyField1],    --MemberID  
 [KeyField2],    --ClaimID  
 [KeyField3],    --ClaimPaymentID-PaymentPeriodNo  
 [Field1],   --EMPLOYEE ID  
 [Field2],   --SSN  
 [Field3],    --NET BENEFIT AMOUNT FOR PERIOD  
 [Field4],    --BENEFIT END DATE  
 [Field19],   --ClaimPaymentID  
 [Field20],    --DaysInPaymentPeriod  
 [Field21],    --PaymentPeriodBeginDate  
 [Field22],   --PaymentPeriodEndDate  
 [Field23],   --PartialPaymentPeriod  
 [Field24],   --PaymentPeriodNo  
 [Field25],   --PaymentPeriodAmount  
 [Field26],   --Calculated Payment Amount without Remainder  
 [Field27]   --Calculated Payment Remainder  
)  
SELECT DISTINCT  
 getdate(),    --mapDataChangeDate  
 @intJobID,    --mapJobID  
 @intJobRunLogID,   --mapJobRunLogID  
 0,     --mapDirectionFlag  
 @intSystemID,    --mapSystemID  
 @intClientID,    --mapClientID  
 'D2',     --mapRecordType  
 t2.MemberID,                    --KeyField1  
 t2.ClaimID,                     --KeyField2  
 CAST(t2.ClaimPaymentID as varchar) + '-' + CAST(t.PaymentPeriodNo as varchar),   --KeyField3  
 LTRIM(RTRIM(t2.ClaimantCustomerID)),    --Field1 = EMPLOYEE ID  
 t2.SSN,        --Field2 = SSN  
 CONVERT(decimal(25,2),t.PaymentPeriodCalcAmount),  --Field3 = NET BENEFIT AMOUNT FOR PERIOD  
 CONVERT(varchar,t.PaymentPeriodCalcEndDate,112),   --Field4 = BENEFIT END DATE  
 CAST(t2.ClaimPaymentID as varchar),    --Field19 = ClaimPaymentID  
 t.PaymentPartialDays,      --Field20 = DaysInPaymentPeriod  
 t.PaymentPeriodCalcStartDate,     --Field21 = PaymentPeriodBeginDate  
 t.PaymentPeriodCalcEndDate,     --Field22 = PaymentPeriodEndDate  
 t.PaymentPartialYN,      --Field23 = PartialPaymentPeriod  
 t.PaymentPeriodNo,      --Field24 = PaymentPeriodNo (counter to keep up with multiple payments in a given period)  
 t.PaymentPeriodAmount,        --Field25 = PaymentPeriodAmount   
 t.PaymentPeriodCalcAmount,                                --Field26 = Calculated Payment Amount without Remainder  
 t.PaymentPeriodCalcRemainder                          --Field27 = Balance of Payment Remainding to be paid  
FROM #tmpCalcPayments t  
 INNER JOIN #tmpPayments t2  
  ON t.ClaimPaymentID = t2.ClaimPaymentID  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
  
/******************************************************************  
  
 Payment Remainder Logic  
    
*******************************************************************/  
  
  
CREATE TABLE #tmpRemainderPayments  
(  
  TotalCalcPaymentAmount  decimal(25,2),  
  TotalPaymentAmount  decimal(25,2),  
  RemainderPaymentAmount  decimal(25,2),  
  ClaimPaymentID  varchar(255)  
  
 )  
  
CREATE TABLE #tmpRemainderPeriods  
(  
  ClaimPaymentID  varchar(255),  
  PaymentPeriod  varchar(255) NULL  
 )  
   
SET @varLogMsg = 'INSERT #tmpRemainderPayments'  
    
INSERT INTO #tmpRemainderPayments  
(  
  TotalCalcPaymentAmount,  
  TotalPaymentAmount,  
  RemainderPaymentAmount,  
  ClaimPaymentID  
)  
SELECT  
  SUM(cast(field3 as decimal(18,2))) as TotalCalcPaymentAmount,  
  Field25 as TotalPaymentAmount,  
  cast(Field25 as decimal(25,2)) - SUM(cast(field3 as decimal(25,2))) as RemainderPaymentAmount,  
  Field19 as ClaimPaymentID  
FROM DataIOGenericBAS_232   
WHERE mapJobID = @intJobID  
AND   mapRecordType = 'D2'  
GROUP BY  
  Field25,field19  
HAVING  
  ABS(cast(Field25 as decimal(25,2)) - SUM(cast(field3 as decimal(25,2)))) > 0.0  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
SET @varLogMsg = 'INSERT #tmpRemainderPeriods'  
  
INSERT INTO #tmpRemainderPeriods  
(  
  ClaimPaymentID,  
  PaymentPeriod  
)  
SELECT  
  Field19 as ClaimPaymentID,  
  MIN(CAST(Field24 as int)) as PaymentPeriod  
FROM DataIOGenericBAS_232 DO  
 INNER JOIN #tmpRemainderPayments t  
   on t.ClaimPaymentID = Field19  
   AND DO.mapJobID = @intJobID  
   and DO.mapRecordType = 'D2'  
GROUP BY Field19  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
  
SET @varLogMsg = 'UPDATE #tmpRemainderPeriods to 0 for NULL values (weeks w/o partial payment period)'  
  
UPDATE t  
SET PaymentPeriod = 0  
FROM #tmpRemainderPeriods t  
WHERE PaymentPeriod IS NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
SET @varLogMsg = 'UPDATE DataIOGenericBAS_232 with remainders into totals'  
  
UPDATE DO  
SET Field28 = t3.RemainderPaymentAmount,  
    Field3 = CAST(Field3 as decimal(25,2)) +  t3.RemainderPaymentAmount  
FROM #tmpRemainderPayments t3   
       INNER JOIN #tmpRemainderPeriods t4   
   ON t3.ClaimPaymentID = t4.ClaimPaymentID  
       INNER JOIN DataIOGenericBAS_232 DO  
   ON DO.Field19 = t3.ClaimPaymentID  
   AND DO.mapJobID = @intJobID  
   AND DO.mapRecordType = 'D2'  
   AND Field24 = t4.PaymentPeriod  
  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
/******************************************************************  
 Insert Trailer Record  
*******************************************************************/  
  
SET @varLogMsg = 'Insert Trailer Record'  
  
DECLARE @intCount as int  
DECLARE @decAmount as decimal(25,2)  
  
SELECT @intCount = COUNT(*)  
FROM DataIOGenericBAS_232  
where mapJobID = @intJobID  
AND mapErrorCode IS NULL  
  
SELECT @decAmount = SUM(CONVERT(decimal(25,2),Field3))  
FROM DataIOGenericBAS_232  
where mapJobID = @intJobID  
AND mapErrorCode IS NULL  
  
INSERT INTO DataIOGenericBAS_232  
(  
 [mapDataChangeDate],   
 [mapJobID],   
 [mapJobRunLogID],   
 [mapDirectionFlag],   
 [mapSystemID],   
 [mapClientID],   
 [mapRecordType],   
 [KeyField1],
 
 --PK added start 9/26 
 [KeyField2],
 [KeyField3],  
 --PK added end 9/26
 
 [Field1],   
 [Field2],   
 [Field3]  
)  
  
SELECT DISTINCT   
 getdate(),    --mapDataChangeDate  
 @intJobID,    --mapJobID  
 @intJobRunLogID,   --mapJobRunLogID  
 0,     --mapDirectionFlag  
 @intSystemID,    --mapSystemID  
 @intClientID,    --mapClientID  
 'T',    --mapRecordType  
 'TrailerRecord',   --KeyField1 
 
 --PK added start 9/26
 'TrailerRecord',   --KeyField2 
 'TrailerRecord',   --KeyField3 
 --PK added end 9/26 
 
 'T',     --Field1  
 CONVERT(varchar,@intCount),  --Field2  
 CONVERT(varchar,@decAmount) --Field3  
  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
/******************************************************************  
 Format Fields  
*******************************************************************/  
SET @varLogMsg = 'Format Benefit End Date as MMDDCCYY'  
  
EXEC sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOGenericBAS_232','Field4',999  
  
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg  
  
  
  
/******************************************************************  
 DROP TEMP TABLES  
*******************************************************************/  
DROP TABLE #tmpPayments  
DROP TABLE #tmpCalcPayments  
DROP TABLE #tmpRemainderPayments  
DROP TABLE #tmpRemainderPeriods  
  
  
END TRY  
BEGIN CATCH  
  
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
  
 -- Store the Error Message in the var  
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
  
 /*************************************************************************  
 Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  
  
 RAISERROR(@varMessage, 16, 1)  
  
END CATCH;

go

DBA.stagetodbo
go
