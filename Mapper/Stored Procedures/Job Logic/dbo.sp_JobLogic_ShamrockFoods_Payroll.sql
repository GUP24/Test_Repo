CREATE PROCEDURE [STAGE].[sp_JobLogic_ShamrockFoods_Payroll]  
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
  
Authors : Larry Huse 02/22/2017 - QC #207278
     
History : 

Notes :  
  
*******************************************************************/  

DECLARE @varMessage VARCHAR(255)                        
DECLARE @varSPName VARCHAR(50)                        
                        
DECLARE @varStoredProc VARCHAR(200)                        
DECLARE @varLogMsg  VARCHAR(500)                        
DECLARE @nDetailRecordCount INT                        
DECLARE @vcRegValue VARCHAR(255)                    
                     
DECLARE @dteCurrentDate DATETIME                      
declare @dteCurrentDateString varchar(10)
DECLARE @dteBeginDate DATETIME         
declare @dteBeginDateString varchar(10)             
DECLARE @dteEndDate DATETIME           
declare @dteEndDateString varchar(10)       

declare @PayGroup varchar(3)    
declare @UrgentRunString varchar(1)
declare @UrgentRun bit

  
BEGIN TRY  
  
SET @varSPName = object_name(@@procid)    
  
/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
SET @varLogMsg = 'Set Run Date'                         
                        
EXEC sp_mapGetDBRegValue @intClientID,                         
       @intJobID,                         
       'JobRunDate',                        
       @vcRegValue OUTPUT                        
                               
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                        
BEGIN                        
 SET @dteCurrentDateString = CONVERT(varchar(10), GetDate(), 110)       
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)
END                        
ELSE                        
BEGIN                        
 SET @dteCurrentDateString = CONVERT(varchar(10), @vcRegValue, 110)                         
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)
END                        

set @varLogMsg = @varLogMsg + ' ' + @dteCurrentDateString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

SET @vcRegValue = NULL                        
                        
SET @varLogMsg = 'Set PayGroup'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'PayGroup',                  
       @vcRegValue OUTPUT                  

                        
if (@vcRegValue is null)
begin
	select @PayGroup = '001'
end                   
else
	begin
		select @PayGroup = @vcRegValue
	end

set @varLogMsg = @varLogMsg + ' ' + @PayGroup

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

SET @vcRegValue = NULL                        
                        
SET @varLogMsg = 'Set UrgentRun'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'UrgentRun',                  
       @vcRegValue OUTPUT                  

                        
if (@vcRegValue is null or ISNUMERIC(@vcRegValue) = 0)
begin
	select @UrgentRun = 0
end                   
else
	begin
		select @UrgentRunString = @vcRegValue
		select @UrgentRun = convert(bit,@UrgentRunString)
	end

set @varLogMsg = @varLogMsg + ' ' + @UrgentRunString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         


SET @vcRegValue = NULL                        

                        
SET @varLogMsg = 'Set Custom Job Begin Date'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobBeginDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
	SET @dteBeginDate =   DATEADD(Day,-15,@dteCurrentDate)   
	set @dteBeginDateString = convert(varchar(10),@dteBeginDate,101)
END                  
ELSE                  
BEGIN                  
 SET @dteBeginDateString = CONVERT(varchar(10), @vcRegValue, 101)                   
 set @dteBeginDate = convert(datetime,@dteBeginDateString)
END                  
                  
SET @vcRegValue = NULL    

set @varLogMsg = @varLogMsg + ' ' + @dteBeginDateString


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        

SET @vcRegValue = NULL                        
                        
SET @varLogMsg = 'Set Custom Job End Date'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobEndDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
	SET @dteEndDate =   DATEADD(Day,-2,@dteCurrentDate)                      
	set @dteEndDateString = convert(varchar(10),@dteEndDate,101)
END                  
ELSE                  
BEGIN                  
	SET @dteEndDateString = CONVERT(varchar(10), @vcRegValue, 101)                   
	set @dteEndDate = convert(datetime,@dteEndDateString,101)
END                  
                  
SET @vcRegValue = NULL    

set @varLogMsg = @varLogMsg + ' ' + @dteEndDateString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                    
                      
/******************************************************************                        
  Header Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Record Mapping'                         
                      
                      
                       
                      
INSERT INTO DataIOGeneric           
(                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 mapActionCode,                      
 mapErrorCode,              
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2,                      
 Field3,                      
 Field4                      
)                      
SELECT DISTINCT                        
 @intJobID,               -- mapJobID                        
 @intJobRunLogID,             -- mapJobRunLogID                        
 0,                 -- mapDirectionFlag                        
 @intSystemID,              -- mapSystemID                        
 @intClientID,              -- mapClientID                        
 'H',                -- mapRecordType                        
 NULL,    -- mapActionCode                        
 NULL,                -- mapErrorCode                        
 'H',                -- KeyField1                        
 'H',                -- KeyField2                        
 'H',                -- KeyField3                      
 'H',                -- RecordType                      
 REPLACE(CONVERT(varchar(10), @dteCurrentDate, 110),'-',''),    -- Create Date                      
 REPLACE(CONVERT(varchar(10), @dteBeginDate, 110),'-',''),   -- Reporting Begin Date                      
 REPLACE(CONVERT(varchar(10), @dteEndDate, 110),'-','')    -- Reporting End Date                      
                        
                      
                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                      
/******************************************************************                        
  Detail Record Mapping                        
*******************************************************************/                        
                         
SET @varLogMsg = 'Detail Record Mapping';                      

 
 
create table #WeeklyAmounts
(
	MemberID			int,
	ClaimID				int,
	ClaimPaymentID		int,
	ComponentBeginDate		datetime,
	ComponentEndDate		datetime,
	PaymentPeriodBeginDate	varchar(10),
	PaymentPeriodEndDate	varchar(10),
	GrossPaymentAmount	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime

)
	

create table #WeeklyAmountsSummary
(
	IdentityID			int identity(1,1),
	ClaimID				int,
	ClaimPaymentID		int,
	ComponentBeginDate		datetime,
	ComponentEndDate		datetime,
	PaymentPeriodBeginDate	varchar(10),
	PaymentPeriodEndDate	varchar(10),
	GrossPaymentAmount	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime
);		                
   
create table #WeeklySummaryValues
(
	IdentityID			int identity(1,1),
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossPaymentAmount	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime
);           
   

create table #WeeklySummaryValueStrings
(
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	varchar(255),
	PaymentEndDate		varchar(255),
	GrossPaymentAmount	varchar(255),
	NonPayablePeriodBeginDate	varchar(255),
	NonPayablePeriodEndDate		varchar(255)
);           
                        
                
insert into #WeeklyAmounts
SELECT                  
CP.MemberID,                    
 CP.ClaimID,                        
 CP.ClaimPaymentID,                 
 COMP.BeginDate,                           
 COMP.EndDate,                         
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),                           
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),    
 CASE   --GrossPaymentAmount                                          
 WHEN COMPRef.ComponentCode in ('BB','PBB','RBB','RHBB')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
 END as GrossPaymentAmount,                                
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.EndDate       
  end as       NonPayablePeriodEndDate 
 FROM DataIOClaimPaymentDetail COMP                          
 INNER JOIN  DataIOClaimPayment CP                      
  ON  COMP.ClaimID = CP.ClaimID  
	AND COMP.mapJobID = CP.mapJobID     
	and COMP.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable COMPRef                          
  ON COMP.ComponentCode = COMPRef.ComponentCode AND COMP.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
 WHERE                      
  COMP.mapJobID = @intJobID   
  
   


insert into #WeeklyAmountsSummary
select ClaimID,
	ClaimPaymentID, 
	ComponentBeginDate,
	ComponentEndDate,
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	SUM(ISNULL(GrossPaymentAmount,0)) as GrossPaymentAmount,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate
from #WeeklyAmounts
group by ClaimID,
	ClaimPaymentID, 
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	ComponentBeginDate,
	ComponentEndDate,
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate

	
  
insert into #WeeklySummaryValueStrings
select ClaimID,
	ClaimPaymentID
	,REPLACE(CONVERT(varchar(10), PaymentPeriodBeginDate, 110),'-','') as PaymentBeginDate
	,REPLACE(CONVERT(varchar(10), PaymentPeriodEndDate, 110),'-','') as PaymentEndDate
	,ltrim(rtrim(str(GrossPaymentAmount,11,2)))
	,REPLACE(CONVERT(varchar(10), NonPayablePeriodBeginDate, 110),'-','') as NonPayablePeriodBeginDate
	,REPLACE(CONVERT(varchar(10), NonPayablePeriodEndDate, 110),'-','') as NonPayablePeriodEndDate
from #WeeklyAmountsSummary

                      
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
 Field2,                      
 Field3,                      
 Field4,                      
Field5,                      
 Field6,                      
 Field7,                      
 Field8,                      
 Field9,                      
 Field10,                      
 Field11
)                        
SELECT DISTINCT                      
 @intJobID,                                -- mapJobID                        
 @intJobRunLogID,                              -- mapJobRunLogID                        
 0,                                  -- mapDirectionFlag                        
 @intSystemID,                               -- mapSystemID                        
 @intClientID,                               -- mapClientID                        
 'D',                                 -- mapRecordType                        
 CP.ClaimID,                               -- KeyField1                        
 CP.ClaimPaymentID,                               -- KeyField2                        
  case
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0 and len(ltrim(rtrim(ELIG.EmployeeId))) = 0
		then R8.EmployeeIdentifier
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0
		then ltrim(rtrim(ELIG.EmployeeId))
	else
		ltrim(rtrim(CLI.EmployeeID))
 end +'-'
	+ #WeeklySummaryValueStrings.PaymentBeginDate 
	+ '-'+#WeeklySummaryValueStrings.PaymentEndDate
	+ '-'+isnull(#WeeklySummaryValueStrings.NonPayablePeriodBeginDate,'')
	+ '-'+isnull(#WeeklySummaryValueStrings.NonPayablePeriodEndDate,'')
	+ '-'+#WeeklySummaryValueStrings.GrossPaymentAmount,       -- KeyField3                      
 'D',           -- Field1 -- RecordType                      
 case
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0 and len(ltrim(rtrim(ELIG.EmployeeId))) = 0
		then R8.EmployeeIdentifier
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0
		then ltrim(rtrim(ELIG.EmployeeId))
	else
		ltrim(rtrim(CLI.EmployeeID))
 end,   -- Field2   -- EmployeeID
 '2S', -- Field3 -- Earning Code
 '1', -- Field4 - Hours or Unit
	#WeeklySummaryValueStrings.GrossPaymentAmount , -- Field5 - Gross Payment Amount
	R8.OrganizationGroupIdentifier, -- Field6 - CompanyCode
 convert(varchar(40),convert(varchar(20),ltrim(rtrim(MEM.NameLast))) 
	+ ',' 
	+ convert(varchar(19),ltrim(rtrim(MEM.NameFirst)))), -- Field7 - Employee Name
 #WeeklySummaryValueStrings.PaymentBeginDate,                 -- Field8 -- Payment Begin Date
 #WeeklySummaryValueStrings.PaymentEndDate,                 -- Field9  -- Payment end Date                   
	#WeeklySummaryValueStrings.NonPayablePeriodBeginDate , -- Field10
	#WeeklySummaryValueStrings.NonPayablePeriodEndDate  -- Field11

 FROM                 
 DataIOClaimPayment CP                 
 LEFT JOIN DataIOMember MEM                      
  ON  CP.MemberID = MEM.MemberID AND MEM.mapJobID =@intJobID                
 INNER JOIN  DataIOClaimantInfo CI                        
  ON  CP.ClaimID = CI.ClaimID  AND CI.mapJobID=@intJobID                        
INNER JOIN DataIOInsuredClaimInfo CLI
	ON CLI.mapJobID = CP.mapJobID
	AND CLI.ClaimID = CP.ClaimID
 INNER JOIN DataIOIndividualAgreement IA                          
  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID                       
 INNER JOIN  DataIOSTDClaimCoverage STD                        
  ON  CP.ClaimID = STD.ClaimID  AND STD.mapJobID =@intJobID                
 INNER JOIN DataIOClaimStatus CS            
  ON CP.ClaimID = CS.ClaimID            
  AND CP.mapJobID = CS.mapJobID        
  inner join DataIOIndividualPlan IP
	on CP.ClaimID = IP.ClaimID
		and CP.mapJobID = IP.mapJobID
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
			--and ((@UrgentRun = 0 and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM'))
			--	or @UrgentRun = 1)
 INNER JOIN carOCIBASClaimStatusMapping M            
  ON M.BASEventCode = CS.ClaimStatusEventCode            
  AND M.BASTypeCode = CS.ClaimStatusTypeCode            
  AND M.BASReasonCode = CS.ClaimStatusReasonCode            
  inner join #WeeklySummaryValueStrings
	on CP.ClaimPaymentID = #WeeklySummaryValueStrings.ClaimPaymentID      
		and CP.ClaimID = #WeeklySummaryValueStrings.ClaimID 
 LEFT JOIN DataIOTCSDemo ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.EmployeeTaxPayerId  AND MEM.mapJobID = ELIG.mapJobID                       
LEFT JOIN dwMapRecord8 R8                    
   ON  R8.EmployeeIdentifier = ELIG.EmployeeId  AND R8.mapJobID = ELIG.mapJobID                  
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      

                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                      
                      
                      
                      
/******************************************************************                        
  Trailer Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Trailer Record Mapping'                         
                      
                      
INSERT INTO DataIOGeneric (                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 mapActionCode,                      
 mapErrorCode,                      
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2)                      
SELECT DISTINCT                        
 @intJobID,          -- mapJobID                        
 @intJobRunLogID,        -- mapJobRunLogID                        
 0,            -- mapDirectionFlag                        
 @intSystemID,         -- mapSystemID                        
 @intClientID,         -- mapClientID                        
 'T',           -- mapRecordType                        
 NULL,           -- mapActionCode                        
 NULL,           -- mapErrorCode                        
 'T',           -- KeyField1                        
 'T',           -- KeyField2       
 'T',           -- KeyField3                      
 'T',           -- RecordType                      
 REPLACE(STR(@nDetailRecordCount, 5), ' ', '0') -- Number of Records                      
                      
                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                       
                      
                        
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
                      
END CATCH

go

dba.stagetodbo

go
