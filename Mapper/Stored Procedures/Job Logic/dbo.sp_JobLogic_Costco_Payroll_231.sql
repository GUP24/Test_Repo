CREATE PROCEDURE stage.sp_JobLogic_Costco_Payroll_231  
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
  
Authors : Larry Huse 9/22/16 - QC #206639
     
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
	SET @dteBeginDate =   DATEADD(Day,-9,@dteCurrentDate)   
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
	SET @dteEndDate =   DATEADD(Day,-3,@dteCurrentDate)                      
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
                      
                      
                       
                      
INSERT INTO DataIOGeneric_231           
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
	PerAmount			decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	CheckAmount			decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	PartialBenefitPaymentIndicator	bit,
	ClaimPaymentStatusCodeInFCOMOrSCOM bit,
	Overpayment bit

)
	

create table #WeeklyAmountsSummary
(
	IdentityID			int identity(1,1),
	ClaimID				int,
	ClaimPaymentID		int,
	ComponentBeginDate		datetime,
	ComponentEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	PartialBenefitPaymentIndicator	bit,
	ClaimPaymentStatusCodeInFCOMOrSCOM bit,
	Overpayment bit
);		                
   
create table #WeeklySummaryValues
(
	IdentityID			int identity(1,1),
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int,
	PartialBenefitPaymentIndicator	bit,
	Overpayment bit
);           

create table #InsertWeeklySummaryValuesRecords
(
	IdentityID			int identity(1,1),
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int,
	PartialBenefitPaymentIndicator	bit,
	Overpayment bit
);   
		   
create table #WeeklySummaryValuesLessThanOneWeek
(
	IdentityID			int identity(1,1),
	OriginalIdentityID	int,
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int,
	PartialBenefitPaymentIndicator	bit,
	Overpayment bit
);           

create table #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
(
	IdentityID			int identity(1,1),
	ClaimID				int,
	ClaimPaymentID		int,
	RecordCount			int,
	Overpayment bit
);           

create table #WeeklySummaryValuesSummaryTotals
(
	IdentityID			int identity(1,1),
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	PartialBenefitPaymentIndicator	bit,
	Overpayment bit
);           

create table #WeeklySummaryValueTotals
(
	ClaimID				int,
	ClaimPaymentID		int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	Overpayment bit
);           

create table #WeeklySummaryTotalsByClaimIDAndClaimPaymentID
(
	ClaimID				int,
	ClaimPaymentID		int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	Overpayment bit
);           

create table #WeeklySummaryValueDifferences
(
	ClaimID				int,
	ClaimPaymentID		int,
	GrossWeeklyBenefitOriginal	decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffsetOriginal		decimal(15,2),
	WeeklyOffset		decimal(15,2),
	WeeklyOffsetAndReductionsOriginal	decimal(15,2),
	WeeklyOffsetAndReductions	decimal(15,2),
	NetBenefitAmountOriginal	decimal(15,2),
	NetBenefitAmount	decimal(15,2),
	CheckAmountOriginal			decimal(15,2),
	CheckAmount			decimal(15,2),
	WorkersCompOffsetOriginal	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	SSDIOffsetOriginal			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateDisabilityOffsetOriginal	decimal(15,2),
	StateDisabilityOffset	decimal(15,2),
	ThirdPartySettlementOriginal	decimal(15,2),
	ThirdPartySettlement	decimal(15,2),
	MotorVehicleSettlementOriginal	decimal(15,2),
	MotorVehicleSettlement	decimal(15,2),
	Overpayment bit
);           

create table #WeeklySummaryValueStrings
(
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	varchar(255),
	PaymentEndDate		varchar(255),
	GrossWeeklyBenefit	varchar(255),
	WeeklyOffset		varchar(255),
	WeeklyOffsetAndReductions	varchar(255),
	NetBenefitAmount	varchar(255),
	CheckAmount			varchar(255),
	WorkersCompOffset	varchar(255),
	SSDIOffset			varchar(255),
	StateDisabilityOffset	varchar(255),
	ThirdPartySettlement	varchar(255),
	MotorVehicleSettlement	varchar(255),
	NonPayablePeriodBeginDate	varchar(255),
	NonPayablePeriodEndDate		varchar(255),
	PartialBenefitPaymentIndicator varchar(255)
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
 case -- PerAmount
  WHEN COMPRef.ComponentCode='PER'  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount
else 0
	end,                     
 CASE   --GrossWeeklyBenefit                                          
 WHEN COMPRef.ComponentCategoryCode='BEN'  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
 WHEN COMPRef.ComponentCode in ('PER','MISCAD')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount
 END as GrossWeeklyBenefit,                                
 CASE --WeeklyOffSet                      
 WHEN COMPRef.ComponentCategoryCode='OFF' AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END as WeeklyOffset,                               
 CASE --WeeklyOffSetAndReductions                      
 WHEN COMPRef.ComponentCategoryCode in ('OFF','RED') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END as WeeklyOffsetAndReductions,                               
 CASE --WorkersCompOffset                      
 WHEN COMPRef.ComponentCode in ('WCT','WCP','ESTWC') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END as WorkersCompOffset,
 CASE --SSDIOffset
 WHEN COMPRef.ComponentCode in ('ETSS','FSS','PSS') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END as SSDIOffset,
  CASE --StateDisabilityOffset
 WHEN COMPRef.ComponentCode in ('ESTSD','SD','EO') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END as StateDisabilityOffset,
  CASE --ThirdPartySettlement
 WHEN COMPRef.ComponentCode in ('3RDPTY') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END as ThirdPartySettlement,
  CASE --MotorVehicleSettlement
 WHEN COMPRef.ComponentCode in ('AUTOLB','NOF') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.ComponentAmount
 END as MotorVehicleSettlement,
 CP.ClaimPaymentAmount, -- CheckAmount
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.EndDate       
  end as       NonPayablePeriodEndDate ,
  case when COMPRef.ComponentCode in ('PBB','RBB') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  then 1 else 0 end              ,
  case when CPS.ClaimPaymentStatusCode IN ('SCOM','FCOM')
	then 1
  else 0
  end,
  0 as Overpayment
 FROM DataIOClaimPaymentDetail_231 COMP                          
 INNER JOIN  DataIOClaimPayment_231 CP                      
  ON  COMP.ClaimID = CP.ClaimID  
	AND COMP.mapJobID = CP.mapJobID     
	and COMP.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable_231 COMPRef                          
  ON COMP.ComponentCode = COMPRef.ComponentCode AND COMP.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_231 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
			--and ((@UrgentRun = 0 and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM'))
			--	or @UrgentRun = 1)
 WHERE                      
  COMP.mapJobID = @intJobID   
  
/* NEW */
insert into #WeeklyAmounts
SELECT                  
CP.MemberID,                    
 CP.ClaimID,                        
 CP.ClaimPaymentID,                 
 COMP.BeginDate,                           
 COMP.EndDate,                         
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),                           
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),    
 0 ,-- PerAmount
 COMP.ComponentAmount as GrossWeeklyBenefit,   --GrossWeeklyBenefit                                          
 0 as WeeklyOffset,                               
 0  as WeeklyOffsetAndReductions,                               
 0 as WorkersCompOffset,
 0 as SSDIOffset,
 0 as StateDisabilityOffset,
 0 as ThirdPartySettlement,
 0 as MotorVehicleSettlement,
 CP.ClaimPaymentAmount, -- CheckAmount
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
  COMP.EndDate       
  end as       NonPayablePeriodEndDate ,
  case when COMPRef.ComponentCode in ('PBB','RBB') AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  then 1 else 0 end              ,
  case when CPS.ClaimPaymentStatusCode IN ('SCOM','FCOM')
	then 1
  else 0
  end,
  1 as Overpayment
 FROM DataIOClaimPaymentDetail_231 COMP                          
 INNER JOIN  DataIOClaimPayment_231 CP                      
  ON  COMP.ClaimID = CP.ClaimID  
	AND COMP.mapJobID = CP.mapJobID     
	and COMP.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable_231 COMPRef                          
  ON COMP.ComponentCode = COMPRef.ComponentCode AND COMP.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_231 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
			--and ((@UrgentRun = 0 and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM'))
			--	or @UrgentRun = 1)
 WHERE                      
  COMP.mapJobID = @intJobID   
  and COMPRef.ComponentCode = 'OVPR'
  and exists (select *
				from #WeeklyAmounts
				where #WeeklyAmounts.ClaimPaymentID = COMP.ClaimPaymentID)

/* END NEW */
   

update #WeeklyAmounts
set #WeeklyAmounts.PartialBenefitPaymentIndicator = 1
from #WeeklyAmounts
	inner join #WeeklyAmounts wa2
		on #WeeklyAmounts.ClaimID = wa2.ClaimID
			and #WeeklyAmounts.ClaimPaymentID = wa2.ClaimPaymentID
			and #WeeklyAmounts.PaymentPeriodBeginDate = wa2.PaymentPeriodBeginDate
			and #WeeklyAmounts.PaymentPeriodEndDate = wa2.PaymentPeriodEndDate
			and wa2.PartialBenefitPaymentIndicator = 1


insert into #WeeklyAmountsSummary
select ClaimID,
	ClaimPaymentID, 
	ComponentBeginDate,
	ComponentEndDate,
	SUM(ISNULL(GrossWeeklyBenefit,0)) as GrossWeeklyBenefit,
	SUM(ISNULL(WeeklyOffset,0) * -1.00) as WeeklyOffset,
	SUM(ISNULL(WeeklyOffsetAndReductions,0) * -1.00) as WeeklyOffsetAndReductions,
	SUM(ISNULL(GrossWeeklyBenefit,0)-(ISNULL(WeeklyOffsetAndReductions,0) * -1.00)-PerAmount) as NetBenefitAmount,
	SUM(ISNULL(GrossWeeklyBenefit,0)-(ISNULL(WeeklyOffsetAndReductions,0) * -1.00)-PerAmount) as CheckAmount,
	--isnull(CheckAmount,0) as CheckAmount,
	SUM(ISNULL(WorkersCompOffset,0) * -1.00)  as WorkersCompOffset,
	SUM(ISNULL(SSDIOffset,0) * -1.00) as SSDIOffset,
	SUM(ISNULL(StateDisabilityOffset,0) * -1.00)  as StateDisabilityOffset,
	SUM(ISNULL(ThirdPartySettlement,0) * -1.00) as ThirdPartySettlement,
	SUM(ISNULL(MotorVehicleSettlement,0) * -1.00) as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate,
	convert(bit,max(convert(int,PartialBenefitPaymentIndicator))),
	ClaimPaymentStatusCodeInFCOMOrSCOM,
	Overpayment
from #WeeklyAmounts
group by ClaimID,
	ClaimPaymentID, 
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	--CheckAmount,
--	PartialBenefitPaymentIndicator,
	ComponentBeginDate,
	ComponentEndDate,
	ClaimPaymentStatusCodeInFCOMOrSCOM,
	Overpayment

	
  
delete
from #WeeklyAmountsSummary
where GrossWeeklyBenefit = 0
	and WeeklyOffset = 0
	and WeeklyOffsetAndReductions = 0
	and NetBenefitAmount = 0
	and WorkersCompOffset = 0
	and SSDIOffset = 0
	and StateDisabilityOffset = 0
	and ThirdPartySettlement = 0
	and MotorVehicleSettlement = 0
	and NonPayablePeriodBeginDate is null
	and NonPayablePeriodEndDate is null
	and not exists (select *
					from #WeeklyAmountsSummary was
					where #WeeklyAmountsSummary.ClaimID = was.ClaimID
						and #WeeklyAmountsSummary.ClaimPaymentID = was.ClaimPaymentID
						and was.NonPayablePeriodBeginDate is not null
						and was.NonPayablePeriodEndDate is not null
						and #WeeklyAmountsSummary.ComponentBeginDate = was.NonPayablePeriodBeginDate
						and #WeeklyAmountsSummary.ComponentEndDate = was.NonPayablePeriodEndDate)

--delete
--from #WeeklyAmountsSummary
--where GrossWeeklyBenefit = 0
--	and NonPayablePeriodBeginDate is null
--	and NonPayablePeriodEndDate is null
--	and not exists (select *
--					from #WeeklyAmountsSummary was
--					where #WeeklyAmountsSummary.ClaimID = was.ClaimID
--						and #WeeklyAmountsSummary.ClaimPaymentID = was.ClaimPaymentID
--						and was.NonPayablePeriodBeginDate is not null
--						and was.NonPayablePeriodEndDate is not null
--						and #WeeklyAmountsSummary.ComponentBeginDate = was.NonPayablePeriodBeginDate
--						and #WeeklyAmountsSummary.ComponentEndDate = was.NonPayablePeriodEndDate)


	--and not ((@UrgentRun = 0 and ClaimPaymentStatusCodeInFCOMOrSCOM = 1)
	--	or @UrgentRun = 1)

create table #Dates
(
	BeginDate		datetime,
	EndDate			datetime
)

declare @Index int = 1
declare @MaxInt int = 520
declare @IndexBeginDate datetime
declare @IndexEndDate datetime

select @IndexBeginDate = @dteBeginDate
select @IndexEndDate = @dteEndDate

while (@Index <= @MaxInt)
begin
	insert into #Dates
	select @IndexBeginDate,
		@IndexEndDate

	select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
	select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)


	select @Index = @Index + 1
end

insert into #WeeklySummaryValues
select #WeeklyAmountsSummary.IdentityID,
	CP.ClaimID,
	CP.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	#Dates.EndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), #Dates.EndDate) as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment

from DataIOClaimPayment_231 CP 
	inner join #WeeklyAmountsSummary
		on CP.ClaimPaymentID = #WeeklyAmountsSummary.ClaimPaymentID
			and CP.ClaimID = #WeeklyAmountsSummary.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate >= #Dates.BeginDate
and NonPayablePeriodBeginDate <= #Dates.EndDate
and NonPayablePeriodEndDate > #Dates.EndDate

union

select #WeeklyAmountsSummary.IdentityID,
	CP.ClaimID,
	CP.ClaimPaymentID,
	#Dates.BeginDate,
	NonPayablePeriodEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), NonPayablePeriodEndDate) as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment

from DataIOClaimPayment_231 CP 
	inner join #WeeklyAmountsSummary
		on CP.ClaimPaymentID = #WeeklyAmountsSummary.ClaimPaymentID
			and CP.ClaimID = #WeeklyAmountsSummary.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate < #Dates.BeginDate
and NonPayablePeriodEndDate <= #Dates.EndDate
and NonPayablePeriodEndDate >= #Dates.BeginDate

union

select #WeeklyAmountsSummary.IdentityID,
	CP.ClaimID,
	CP.ClaimPaymentID,
	#Dates.BeginDate,
	#Dates.EndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), #Dates.EndDate) as DaysInIndexWeek ,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment

from DataIOClaimPayment_231 CP 
	inner join #WeeklyAmountsSummary
		on CP.ClaimPaymentID = #WeeklyAmountsSummary.ClaimPaymentID
			and CP.ClaimID = #WeeklyAmountsSummary.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
			or (NonPayablePeriodEndDate < #Dates.BeginDate
				and NonPayablePeriodEndDate > #Dates.EndDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate < #Dates.BeginDate
and NonPayablePeriodEndDate > #Dates.EndDate

union

select #WeeklyAmountsSummary.IdentityID,
	CP.ClaimID,
	CP.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as DaysInIndexWeek ,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment

from DataIOClaimPayment_231 CP 
	inner join #WeeklyAmountsSummary
		on CP.ClaimPaymentID = #WeeklyAmountsSummary.ClaimPaymentID
			and CP.ClaimID = #WeeklyAmountsSummary.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate >= #Dates.BeginDate
and NonPayablePeriodEndDate <= #Dates.EndDate

insert into #WeeklySummaryValues
select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#WeeklyAmountsSummary.ComponentBeginDate,
	#Dates.EndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #Dates.EndDate) as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.ComponentBeginDate <= @dteBeginDate
and #WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate
and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is null

union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#Dates.BeginDate,
	#WeeklyAmountsSummary.ComponentEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), #WeeklyAmountsSummary.ComponentEndDate) as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.ComponentBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.ComponentBeginDate < #Dates.BeginDate
and #WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.BeginDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is null

union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#Dates.BeginDate,
	#Dates.EndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), #Dates.EndDate) as DaysInIndexWeek ,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.BeginDate)
			or (#WeeklyAmountsSummary.ComponentBeginDate < #Dates.BeginDate
				and #WeeklyAmountsSummary.ComponentEndDate > #Dates.EndDate)
where #WeeklyAmountsSummary.ComponentBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.ComponentBeginDate < #Dates.BeginDate
and #WeeklyAmountsSummary.ComponentEndDate > #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is null

union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#WeeklyAmountsSummary.ComponentBeginDate,
	#WeeklyAmountsSummary.ComponentEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as DaysInIndexWeek ,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.ComponentBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
and #WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is null


union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#WeeklyAmountsSummary.ComponentBeginDate,
	#WeeklyAmountsSummary.ComponentEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.ComponentEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.ComponentBeginDate >= @dteBeginDate
and #WeeklyAmountsSummary.ComponentBeginDate >= #Dates.BeginDate
and #WeeklyAmountsSummary.ComponentBeginDate <= #Dates.EndDate
and #WeeklyAmountsSummary.ComponentEndDate <= #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is null


----------------------------




create table #OriginalNonPayableIdentityIDs
(
	IdentityID		int,
	NonPayablePeriodBeginDate		datetime,
	NonPayablePeriodEndDate			datetime
)

insert into #OriginalNonPayableIdentityIDs
select IdentityID,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate
from #WeeklyAmountsSummary
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null

insert into #WeeklySummaryValues
select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#WeeklyAmountsSummary.NonPayablePeriodBeginDate,
	#Dates.EndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	#Dates.EndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.NonPayablePeriodEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.NonPayablePeriodEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.NonPayablePeriodBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.NonPayablePeriodBeginDate >= #Dates.BeginDate
and #WeeklyAmountsSummary.NonPayablePeriodBeginDate <= #Dates.EndDate
and #WeeklyAmountsSummary.NonPayablePeriodEndDate > #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is not null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is not null

union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#Dates.BeginDate,
	#WeeklyAmountsSummary.NonPayablePeriodEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	#Dates.BeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.NonPayablePeriodEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.NonPayablePeriodEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.NonPayablePeriodBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.NonPayablePeriodBeginDate < #Dates.BeginDate
and #WeeklyAmountsSummary.NonPayablePeriodEndDate <= #Dates.EndDate
and #WeeklyAmountsSummary.NonPayablePeriodEndDate >= #Dates.BeginDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is not null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is not null

union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#Dates.BeginDate,
	#Dates.EndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	#Dates.BeginDate as NonPayablePeriodBeginDate,
	#Dates.EndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.NonPayablePeriodEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.NonPayablePeriodEndDate >= #Dates.BeginDate)
			or (#WeeklyAmountsSummary.NonPayablePeriodBeginDate < #Dates.BeginDate
				and #WeeklyAmountsSummary.NonPayablePeriodEndDate > #Dates.EndDate)
where #WeeklyAmountsSummary.NonPayablePeriodBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.NonPayablePeriodBeginDate < #Dates.BeginDate
and #WeeklyAmountsSummary.NonPayablePeriodEndDate > #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is not null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is not null

union

select #WeeklyAmountsSummary.IdentityID,
	#WeeklyAmountsSummary.ClaimID,
	#WeeklyAmountsSummary.ClaimPaymentID,
	#WeeklyAmountsSummary.NonPayablePeriodBeginDate,
	#WeeklyAmountsSummary.NonPayablePeriodEndDate,
	GrossWeeklyBenefit as GrossWeeklyBenefit,
	WeeklyOffset as WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount as NetBenefitAmount,
	CheckAmount as CheckAmount,
	WorkersCompOffset as WorkersCompOffset,
	SSDIOffset as SSDIOffset,
	StateDisabilityOffset as StateDisabilityOffset,
	ThirdPartySettlement as ThirdPartySettlement,
	MotorVehicleSettlement as MotorVehicleSettlement,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklyAmountsSummary
	inner join #Dates
		on (#WeeklyAmountsSummary.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #WeeklyAmountsSummary.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#WeeklyAmountsSummary.NonPayablePeriodEndDate <= #Dates.EndDate
				and #WeeklyAmountsSummary.NonPayablePeriodEndDate >= #Dates.BeginDate)
where #WeeklyAmountsSummary.NonPayablePeriodBeginDate < @dteBeginDate
and #WeeklyAmountsSummary.NonPayablePeriodBeginDate >= #Dates.BeginDate
and #WeeklyAmountsSummary.NonPayablePeriodEndDate <= #Dates.EndDate
			and #WeeklyAmountsSummary.NonPayablePeriodBeginDate is not null
			and #WeeklyAmountsSummary.NonPayablePeriodEndDate is not null

update nonPayableEmpty
set NonPayablePeriodBeginDate = nonPayablePop.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = nonPayablePop.NonPayablePeriodEndDate
from #WeeklySummaryValues nonPayableEmpty
	inner join #WeeklySummaryValues nonPayablePop
		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
			and nonPayableEmpty.PaymentBeginDate = nonPayablePop.PaymentBeginDate
			and nonPayableEmpty.PaymentEndDate = nonPayablePop.PaymentEndDate
			and nonPayablePop.NonPayablePeriodBeginDate >= nonPayablePop.PaymentBeginDate
			and nonPayablePop.NonPayablePeriodEndDate <= nonPayablePop.PaymentEndDate
where nonPayableEmpty.NonPayablePeriodBeginDate is null
and nonPayableEmpty.NonPayablePeriodEndDate is null


delete
from #WeeklySummaryValues
where exists (select *
			from #WeeklySummaryValues v
			where #WeeklySummaryValues.ClaimID = v.ClaimID
				and #WeeklySummaryValues.ClaimPaymentID = v.ClaimPaymentID
				and #WeeklySummaryValues.PaymentBeginDate = v.PaymentBeginDate
				and #WeeklySummaryValues.PaymentEndDate = v.PaymentEndDate
				and v.PaymentBeginDate = v.NonPayablePeriodBeginDate
				and v.PaymentEndDate = v.NonPayablePeriodEndDate)
and #WeeklySummaryValues.NonPayablePeriodBeginDate is null
and #WeeklySummaryValues.NonPayablePeriodEndDate is null

--delete
--from #WeeklySummaryValues
--where exists (select *
--			from #OriginalNonPayableIdentityIDs 
--			where #WeeklySummaryValues.WeeklySummaryID = #OriginalNonPayableIdentityIDs.IdentityID
--				and #WeeklySummaryValues.NonPayablePeriodBeginDate = #OriginalNonPayableIdentityIDs.NonPayablePeriodBeginDate
--				and #WeeklySummaryValues.NonPayablePeriodEndDate = #OriginalNonPayableIdentityIDs.NonPayablePeriodEndDate)

----------------------------


--delete
--from #WeeklySummaryValues
--where GrossWeeklyBenefit = 0
--	and WeeklyOffset = 0
--	and WeeklyOffsetAndReductions = 0
--	and NetBenefitAmount = 0
--	and WorkersCompOffset = 0
--	and SSDIOffset = 0
--	and StateDisabilityOffset = 0
--	and ThirdPartySettlement = 0
--	and MotorVehicleSettlement = 0



insert into #WeeklySummaryValuesLessThanOneWeek
select IdentityID,
	WeeklySummaryID,
	ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	GrossWeeklyBenefit,
	WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset,
	SSDIOffset,
	StateDisabilityOffset,
	ThirdPartySettlement,
	MotorVehicleSettlement,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	TotalDays,
	DaysInIndexWeek,
	NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklySummaryValues
where DaysInIndexWeek < 7
--and TotalDays = DaysInIndexWeek
and not (GrossWeeklyBenefit = 0
	and WeeklyOffset = 0
	and WeeklyOffsetAndReductions = 0
	and NetBenefitAmount = 0
	and WorkersCompOffset = 0
	and SSDIOffset = 0
	and StateDisabilityOffset = 0
	and ThirdPartySettlement = 0
	and MotorVehicleSettlement = 0)

/* lsh 5/17/17 - Added the following insert into #WeeklySummaryValuesLessThanOneWeek for those
instances where there is just one record found less than a week.  Need to find the corresponding
full week as well to combine them together.
*/

insert into #WeeklySummaryValuesLessThanOneWeek
select IdentityID,
	WeeklySummaryID,
	ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	GrossWeeklyBenefit,
	WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset,
	SSDIOffset,
	StateDisabilityOffset,
	ThirdPartySettlement,
	MotorVehicleSettlement,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	TotalDays,
	DaysInIndexWeek,
	NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklySummaryValues
where DaysInIndexWeek = 7
--and TotalDays = DaysInIndexWeek
and not (GrossWeeklyBenefit = 0
	and WeeklyOffset = 0
	and WeeklyOffsetAndReductions = 0
	and NetBenefitAmount = 0
	and WorkersCompOffset = 0
	and SSDIOffset = 0
	and StateDisabilityOffset = 0
	and ThirdPartySettlement = 0
	and MotorVehicleSettlement = 0)
and exists (select *
			from #WeeklySummaryValuesLessThanOneWeek
			where #WeeklySummaryValuesLessThanOneWeek.ClaimID = #WeeklySummaryValues.ClaimID
				and #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID = #WeeklySummaryValues.ClaimPaymentID
				and #WeeklySummaryValuesLessThanOneWeek.PaymentBeginDate >= #WeeklySummaryValues.PaymentBeginDate
				and #WeeklySummaryValuesLessThanOneWeek.PaymentEndDate <= #WeeklySummaryValues.PaymentEndDate
				)



insert into #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
select ClaimID,
	ClaimPaymentID,
	count(*),
	Overpayment
from #WeeklySummaryValuesLessThanOneWeek
group by ClaimID,
	ClaimPaymentID,
	Overpayment
having count(*) > 1

create table #MultiplePaymentsInWeekDetail
(
	IdentityID		int identity(1,1),
	ClaimID			int,
	ClaimPaymentID	int,
	MinIdentityID	int,
	MaxIdentityID	int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	DatesBeginDate		datetime,
	DatesEndDate		datetime,
	Overpayment		bit
)

create table #MultiplePaymentPossibilities
(
	ClaimID			int,
	ClaimPaymentID	int,
	LessThanOneWeekIdentityID	int,
	DatesBeginDate	datetime,
	DatesEndDate	datetime,
	Overpayment		bit
)

create table #MultiplePaymentPossibilitiesPartialVsWholeWeeks
(
	ClaimID			int,
	ClaimPaymentID	int,
	OriginalFullIdentityID	int,
	OriginalPartialIdentityID	int,
	DatesBeginDate	datetime,
	DatesEndDate	datetime,
	Overpayment		bit
)

insert into #MultiplePaymentPossibilities
select #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID,
	minBeginDate.IdentityID,
	#Dates.BeginDate,
	#Dates.EndDate,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek minBeginDate
		on minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and minBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
	inner join #WeeklySummaryValuesLessThanOneWeek maxBeginDate
		on maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and maxBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
			and minBeginDate.IdentityID != maxBeginDate.IdentityID
	inner join #Dates
		on #Dates.BeginDate <= minBeginDate.PaymentBeginDate
			and #Dates.EndDate >= minBeginDate.PaymentEndDate
			and #Dates.BeginDate <= maxBeginDate.PaymentBeginDate
			and #Dates.EndDate >= maxBeginDate.PaymentEndDate
where not (minBeginDate.PaymentBeginDate = maxBeginDate.PaymentBeginDate
				and minBeginDate.PaymentEndDate = maxBeginDate.PaymentEndDate)

union

select #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID,
	maxBeginDate.IdentityID,
	#Dates.BeginDate,
	#Dates.EndDate,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek minBeginDate
		on minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and minBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
	inner join #WeeklySummaryValuesLessThanOneWeek maxBeginDate
		on maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and maxBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
			and minBeginDate.IdentityID != maxBeginDate.IdentityID
	inner join #Dates
		on #Dates.BeginDate <= minBeginDate.PaymentBeginDate
			and #Dates.EndDate >= minBeginDate.PaymentEndDate
			and #Dates.BeginDate <= maxBeginDate.PaymentBeginDate
			and #Dates.EndDate >= maxBeginDate.PaymentEndDate
where not (minBeginDate.PaymentBeginDate = maxBeginDate.PaymentBeginDate
				and minBeginDate.PaymentEndDate = maxBeginDate.PaymentEndDate)


insert into #MultiplePaymentsInWeekDetail

select #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID,
	minBeginDate.IdentityID as MinIdentityID,
	maxBeginDate.IdentityID as MaxIdentityID,
	minBeginDate.PaymentBeginDate as PaymentBeginDate,
	maxBeginDate.PaymentEndDate as PaymentEndDate,
	#Dates.BeginDate as DatesBeginDate,
	#Dates.EndDate as DatesEndDate,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek minBeginDate
		on minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and minBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
			and exists (select *
						from #MultiplePaymentPossibilities
						where minBeginDate.IdentityID = #MultiplePaymentPossibilities.LessThanOneWeekIdentityID
							and #MultiplePaymentPossibilities.ClaimID = minBeginDate.ClaimID
							and #MultiplePaymentPossibilities.ClaimPaymentID = minBeginDate.ClaimPaymentID
							and #MultiplePaymentPossibilities.Overpayment = minBeginDate.Overpayment)
			and minBeginDate.PaymentBeginDate = (select min(PaymentBeginDate)
												From #WeeklySummaryValuesLessThanOneWeek
												where minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
													and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
													and minBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeek.Overpayment
													and exists (select *
																from #MultiplePaymentPossibilities
																where #MultiplePaymentPossibilities.LessThanOneWeekIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
																	and #MultiplePaymentPossibilities.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
																	and #MultiplePaymentPossibilities.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
																	and #MultiplePaymentPossibilities.Overpayment = #WeeklySummaryValuesLessThanOneWeek.Overpayment))
	inner join #WeeklySummaryValuesLessThanOneWeek maxBeginDate
		on maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and maxBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment
			and exists (select *
						from #MultiplePaymentPossibilities
						where maxBeginDate.IdentityID = #MultiplePaymentPossibilities.LessThanOneWeekIdentityID
							and #MultiplePaymentPossibilities.ClaimID = minBeginDate.ClaimID
							and #MultiplePaymentPossibilities.ClaimPaymentID = minBeginDate.ClaimPaymentID
							and #MultiplePaymentPossibilities.Overpayment = minBeginDate.Overpayment)
			and maxBeginDate.PaymentBeginDate = (select max(PaymentBeginDate)
												From #WeeklySummaryValuesLessThanOneWeek
												where maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
													and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
													and maxBeginDate.Overpayment = #WeeklySummaryValuesLessThanOneWeek.Overpayment
													and exists (select *
																from #MultiplePaymentPossibilities
																where #MultiplePaymentPossibilities.LessThanOneWeekIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
																	and #MultiplePaymentPossibilities.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
																	and #MultiplePaymentPossibilities.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
																	and #MultiplePaymentPossibilities.Overpayment = #WeeklySummaryValuesLessThanOneWeek.Overpayment))
			and minBeginDate.IdentityID != maxBeginDate.IdentityID
	inner join #Dates
		on #Dates.BeginDate <= minBeginDate.PaymentBeginDate
			and #Dates.EndDate >= maxBeginDate.PaymentEndDate


insert into #InsertWeeklySummaryValuesRecords
select #WeeklySummaryValuesLessThanOneWeek.WeeklySummaryID,
	#WeeklySummaryValuesLessThanOneWeek.ClaimID,
	#WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID,
	case
		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #MultiplePaymentsInWeekDetail.PaymentBeginDate
			then #MultiplePaymentsInWeekDetail.DatesBeginDate
		else
			#MultiplePaymentsInWeekDetail.PaymentBeginDate
	end,
	case
		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #MultiplePaymentsInWeekDetail.PaymentEndDate
			then #MultiplePaymentsInWeekDetail.DatesEndDate
		else
			#MultiplePaymentsInWeekDetail.PaymentEndDate
	end,
	
	#WeeklySummaryValuesLessThanOneWeek.GrossWeeklyBenefit as GrossWeeklyBenefit,
	#WeeklySummaryValuesLessThanOneWeek.WeeklyOffset as WeeklyOffset,
	#WeeklySummaryValuesLessThanOneWeek.WeeklyOffsetAndReductions as WeeklyOffsetAndReductions,
	#WeeklySummaryValuesLessThanOneWeek.NetBenefitAmount as NetBenefitAmount,
	#WeeklySummaryValuesLessThanOneWeek.CheckAmount as CheckAmount,
	#WeeklySummaryValuesLessThanOneWeek.WorkersCompOffset as WorkersCompOffset,
	#WeeklySummaryValuesLessThanOneWeek.SSDIOffset as SSDIOffset,
	#WeeklySummaryValuesLessThanOneWeek.StateDisabilityOffset as StateDisabilityOffset,
	#WeeklySummaryValuesLessThanOneWeek.ThirdPartySettlement as ThirdPartySettlement,
	#WeeklySummaryValuesLessThanOneWeek.MotorVehicleSettlement as MotorVehicleSettlement,
	null as NonPayablePeriodBeginDate,
	null as NonPayablePeriodEndDate,
	#WeeklySummaryValuesLessThanOneWeek.TotalDays,
	datediff(dd,dateadd(dd,-1,case
		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #WeeklySummaryValuesLessThanOneWeek.PaymentBeginDate
			then #MultiplePaymentsInWeekDetail.DatesBeginDate
		else
			#WeeklySummaryValuesLessThanOneWeek.PaymentBeginDate
	end), case
		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #WeeklySummaryValuesLessThanOneWeek.PaymentEndDate
			then #MultiplePaymentsInWeekDetail.DatesEndDate
		else
			#WeeklySummaryValuesLessThanOneWeek.PaymentEndDate
	end) as DaysInIndexWeek,
	#WeeklySummaryValuesLessThanOneWeek.NonPayableDays as NonPayableDays,
	#WeeklySummaryValuesLessThanOneWeek.PartialBenefitPaymentIndicator,
	#WeeklySummaryValuesLessThanOneWeek.Overpayment
from #MultiplePaymentsInWeekDetail
	inner join #WeeklySummaryValuesLessThanOneWeek
		on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
			or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
where exists (select *
				from #MultiplePaymentsInWeekDetail mp
				where #MultiplePaymentsInWeekDetail.ClaimID = mp.ClaimID
					and #MultiplePaymentsInWeekDetail.ClaimPaymentID = mp.ClaimPaymentID
					and #MultiplePaymentsInWeekDetail.Overpayment = mp.Overpayment
					and #MultiplePaymentsInWeekDetail.IdentityID = mp.IdentityID
					and mp.IdentityID = (select min(mp2.IdentityID)
										from #MultiplePaymentsInWeekDetail mp2
										where mp.ClaimID = mp2.ClaimID
											and mp.ClaimPaymentID = mp2.ClaimPaymentID
											and mp.Overpayment = mp2.Overpayment))


insert into #MultiplePaymentPossibilitiesPartialVsWholeWeeks
select #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID,
	weeklySummaryValues.IdentityID,
	#WeeklySummaryValuesLessThanOneWeek.OriginalIdentityID,
	weeklySummaryValues.PaymentBeginDate,
	weeklySummaryValues.PaymentEndDate,
	weeklySummaryValues.Overpayment
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek
		on #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
			and #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
			and #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.Overpayment = #WeeklySummaryValuesLessThanOneWeek.Overpayment
	inner join #WeeklySummaryValues weeklySummaryValues
		on weeklySummaryValues.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
			and weeklySummaryValues.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
			and weeklySummaryValues.Overpayment = #WeeklySummaryValuesLessThanOneWeek.Overpayment
			and #WeeklySummaryValuesLessThanOneWeek.PaymentBeginDate >= weeklySummaryValues.PaymentBeginDate
				and #WeeklySummaryValuesLessThanOneWeek.PaymentEndDate <= weeklySummaryValues.PaymentEndDate
				and #WeeklySummaryValuesLessThanOneWeek.WeeklySummaryID != weeklySummaryValues.WeeklySummaryID
where 
not exists (select *
				from #InsertWeeklySummaryValuesRecords
				where #WeeklySummaryValuesLessThanOneWeek.ClaimID = #InsertWeeklySummaryValuesRecords.ClaimID
					and #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID = #InsertWeeklySummaryValuesRecords.ClaimPaymentID
					and #WeeklySummaryValuesLessThanOneWeek.Overpayment = #InsertWeeklySummaryValuesRecords.Overpayment
					and weeklySummaryValues.PaymentBeginDate = #InsertWeeklySummaryValuesRecords.PaymentBeginDate
					and weeklySummaryValues.PaymentEndDate = #InsertWeeklySummaryValuesRecords.PaymentEndDate)

insert into #WeeklySummaryValues
select partialIdentity.WeeklySummaryID,
	partialIdentity.ClaimID,
	partialIdentity.ClaimPaymentID,
	fullIdentity.PaymentBeginDate,
	fullIdentity.PaymentEndDate,
	partialIdentity.GrossWeeklyBenefit,
	partialIdentity.WeeklyOffset,
	partialIdentity.WeeklyOffsetAndReductions,
	partialIdentity.NetBenefitAmount,
	partialIdentity.CheckAmount,
	partialIdentity.WorkersCompOffset,
	partialIdentity.SSDIOffset,
	partialIdentity.StateDisabilityOffset,
	partialIdentity.ThirdPartySettlement,
	partialIdentity.MotorVehicleSettlement,
	partialIdentity.NonPayablePeriodBeginDate,
	partialIdentity.NonPayablePeriodEndDate,
	partialIdentity.TotalDays,
	partialIdentity.DaysInIndexWeek,
	partialIdentity.NonPayableDays,
	partialIdentity.PartialBenefitPaymentIndicator,
	partialIdentity.Overpayment
from #MultiplePaymentPossibilitiesPartialVsWholeWeeks mult
	inner join #WeeklySummaryValues fullIdentity
		on mult.OriginalFullIdentityID = fullIdentity.IdentityID
	inner join #WeeklySummaryValues partialIdentity
		on mult.OriginalPartialIdentityID = partialIdentity.IdentityID

delete
from #WeeklySummaryValues
where exists (select *
			from #MultiplePaymentPossibilitiesPartialVsWholeWeeks mult
			where #WeeklySummaryValues.IdentityID = mult.OriginalPartialIdentityID)
				



--insert into #InsertWeeklySummaryValuesRecords
--select #WeeklySummaryValuesLessThanOneWeek.WeeklySummaryID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID,
--	case
--		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #MultiplePaymentsInWeekDetail.PaymentBeginDate
--			then #MultiplePaymentsInWeekDetail.DatesBeginDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentBeginDate
--	end,
--	case
--		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #MultiplePaymentsInWeekDetail.PaymentEndDate
--			then #MultiplePaymentsInWeekDetail.DatesEndDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentEndDate
--	end,
	
--	#WeeklySummaryValuesLessThanOneWeek.GrossWeeklyBenefit as GrossWeeklyBenefit,
--	#WeeklySummaryValuesLessThanOneWeek.WeeklyOffset as WeeklyOffset,
--	#WeeklySummaryValuesLessThanOneWeek.WeeklyOffsetAndReductions as WeeklyOffsetAndReductions,
--	#WeeklySummaryValuesLessThanOneWeek.NetBenefitAmount as NetBenefitAmount,
--	#WeeklySummaryValuesLessThanOneWeek.CheckAmount as CheckAmount,
--	#WeeklySummaryValuesLessThanOneWeek.WorkersCompOffset as WorkersCompOffset,
--	#WeeklySummaryValuesLessThanOneWeek.SSDIOffset as SSDIOffset,
--	#WeeklySummaryValuesLessThanOneWeek.StateDisabilityOffset as StateDisabilityOffset,
--	#WeeklySummaryValuesLessThanOneWeek.ThirdPartySettlement as ThirdPartySettlement,
--	#WeeklySummaryValuesLessThanOneWeek.MotorVehicleSettlement as MotorVehicleSettlement,
--	null as NonPayablePeriodBeginDate,
--	null as NonPayablePeriodEndDate,
--	#WeeklySummaryValuesLessThanOneWeek.TotalDays,
--	datediff(dd,dateadd(dd,-1,case
--		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #MultiplePaymentsInWeekDetail.PaymentBeginDate
--			then #MultiplePaymentsInWeekDetail.DatesBeginDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentBeginDate
--	end), case
--		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #MultiplePaymentsInWeekDetail.PaymentEndDate
--			then #MultiplePaymentsInWeekDetail.DatesEndDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentEndDate
--	end) as DaysInIndexWeek,
--	#WeeklySummaryValuesLessThanOneWeek.NonPayableDays as NonPayableDays,
--	#WeeklySummaryValuesLessThanOneWeek.PartialBenefitPaymentIndicator
--from #MultiplePaymentsInWeekDetail
--	inner join #WeeklySummaryValuesLessThanOneWeek
--		on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
--			or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
--where exists (select *
--				from #MultiplePaymentsInWeekDetail mp
--				where #MultiplePaymentsInWeekDetail.ClaimID = mp.ClaimID
--					and #MultiplePaymentsInWeekDetail.ClaimPaymentID = mp.ClaimPaymentID
--					and #MultiplePaymentsInWeekDetail.IdentityID = mp.IdentityID
--					and mp.IdentityID = (select min(mp2.IdentityID)
--										from #MultiplePaymentsInWeekDetail mp2
--										where mp.ClaimID = mp2.ClaimID
--											and mp.ClaimPaymentID = mp2.ClaimPaymentID))


--insert into #InsertWeeklySummaryValuesRecords
--select max(#WeeklySummaryValuesLessThanOneWeek.WeeklySummaryID) as WeeklySummaryID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID,
--	case
--		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #MultiplePaymentsInWeekDetail.PaymentBeginDate
--			then #MultiplePaymentsInWeekDetail.DatesBeginDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentBeginDate
--	end,
--	case
--		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #MultiplePaymentsInWeekDetail.PaymentEndDate
--			then #MultiplePaymentsInWeekDetail.DatesEndDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentEndDate
--	end,
	
--	sum(#WeeklySummaryValuesLessThanOneWeek.GrossWeeklyBenefit) as GrossWeeklyBenefit,
--	sum(#WeeklySummaryValuesLessThanOneWeek.WeeklyOffset) as WeeklyOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.WeeklyOffsetAndReductions) as WeeklyOffsetAndReductions,
--	sum(#WeeklySummaryValuesLessThanOneWeek.NetBenefitAmount) as NetBenefitAmount,
--	sum(#WeeklySummaryValuesLessThanOneWeek.CheckAmount) as CheckAmount,
--	sum(#WeeklySummaryValuesLessThanOneWeek.WorkersCompOffset) as WorkersCompOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.SSDIOffset) as SSDIOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.StateDisabilityOffset) as StateDisabilityOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.ThirdPartySettlement) as ThirdPartySettlement,
--	sum(#WeeklySummaryValuesLessThanOneWeek.MotorVehicleSettlement) as MotorVehicleSettlement,
--	null as NonPayablePeriodBeginDate,
--	null as NonPayablePeriodEndDate,
--	max(#WeeklySummaryValuesLessThanOneWeek.TotalDays) as TotalDays,
--	datediff(dd,dateadd(dd,-1,case
--		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #MultiplePaymentsInWeekDetail.PaymentBeginDate
--			then #MultiplePaymentsInWeekDetail.DatesBeginDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentBeginDate
--	end), case
--		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #MultiplePaymentsInWeekDetail.PaymentEndDate
--			then #MultiplePaymentsInWeekDetail.DatesEndDate
--		else
--			#MultiplePaymentsInWeekDetail.PaymentEndDate
--	end) as DaysInIndexWeek,
--	min(#WeeklySummaryValuesLessThanOneWeek.NonPayableDays) as NonPayableDays,
--	#WeeklySummaryValuesLessThanOneWeek.PartialBenefitPaymentIndicator
--from #MultiplePaymentsInWeekDetail
--	inner join #WeeklySummaryValuesLessThanOneWeek
--		on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
--			or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
--where exists (select *
--				from #MultiplePaymentsInWeekDetail mp
--				where #MultiplePaymentsInWeekDetail.ClaimID = mp.ClaimID
--					and #MultiplePaymentsInWeekDetail.ClaimPaymentID = mp.ClaimPaymentID
--					and #MultiplePaymentsInWeekDetail.IdentityID = mp.IdentityID
--					and mp.IdentityID = (select min(mp2.IdentityID)
--										from #MultiplePaymentsInWeekDetail mp2
--										where mp.ClaimID = mp2.ClaimID
--											and mp.ClaimPaymentID = mp2.ClaimPaymentID))
--group by #WeeklySummaryValuesLessThanOneWeek.ClaimID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID,
--	#MultiplePaymentsInWeekDetail.DatesBeginDate,
--	#MultiplePaymentsInWeekDetail.DatesEndDate,
--	#MultiplePaymentsInWeekDetail.PaymentBeginDate,
--	#MultiplePaymentsInWeekDetail.PaymentEndDate,
--	#WeeklySummaryValuesLessThanOneWeek.PartialBenefitPaymentIndicator

update #InsertWeeklySummaryValuesRecords
set NonPayablePeriodBeginDate = #WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = #WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodEndDate
from #InsertWeeklySummaryValuesRecords
	inner join #MultiplePaymentsInWeekDetail
		on #InsertWeeklySummaryValuesRecords.ClaimID = #MultiplePaymentsInWeekDetail.ClaimID
			and #InsertWeeklySummaryValuesRecords.ClaimPaymentID = #MultiplePaymentsInWeekDetail.ClaimPaymentID
			and #InsertWeeklySummaryValuesRecords.Overpayment = #MultiplePaymentsInWeekDetail.Overpayment
			and #InsertWeeklySummaryValuesRecords.PaymentBeginDate = case
																		when #MultiplePaymentsInWeekDetail.DatesBeginDate >= #MultiplePaymentsInWeekDetail.PaymentBeginDate
																			then #MultiplePaymentsInWeekDetail.DatesBeginDate
																		else
																			#MultiplePaymentsInWeekDetail.PaymentBeginDate
																	end
			and #InsertWeeklySummaryValuesRecords.PaymentEndDate = case
																		when #MultiplePaymentsInWeekDetail.DatesEndDate <= #MultiplePaymentsInWeekDetail.PaymentEndDate
																			then #MultiplePaymentsInWeekDetail.DatesEndDate
																		else
																			#MultiplePaymentsInWeekDetail.PaymentEndDate
																	end

	inner join #WeeklySummaryValuesLessThanOneWeek
		on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
			or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
where #WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodBeginDate is not null
and #WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodEndDate is not null


create table #SpecialNonPayableDates
(
	BeginDate		datetime,
	EndDate			datetime,
	NumberOfDays	int
)

insert into #SpecialNonPayableDates
select distinct NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	datediff(dd,NonPayablePeriodBeginDate,NonPayablePeriodEndDate) + 1
from #InsertWeeklySummaryValuesRecords
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and not exists (select *
				from #Dates
				where #Dates.BeginDate = NonPayablePeriodBeginDate
					and #Dates.EndDate = NonPayablePeriodEndDate)


update #InsertWeeklySummaryValuesRecords
set NonPayableDays = NumberOfDays * -1,
	DaysInIndexWeek = DaysInIndexWeek - NumberOfDays
from #InsertWeeklySummaryValuesRecords
	inner join #SpecialNonPayableDates
		on #InsertWeeklySummaryValuesRecords.NonPayablePeriodBeginDate = #SpecialNonPayableDates.BeginDate
			and #InsertWeeklySummaryValuesRecords.NonPayablePeriodEndDate = #SpecialNonPayableDates.EndDate


insert into #WeeklySummaryValues
select WeeklysummaryID,
	ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	GrossWeeklyBenefit,
	WeeklyOffset,
	WeeklyOffsetAndReductions,
	NetBenefitAmount,
	CheckAmount,
	WorkersCompOffset,
	SSDIOffset,
	StateDisabilityOffset,
	ThirdPartySettlement,
	MotorVehicleSettlement,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	TotalDays,
	DaysInIndexWeek,
	NonPayableDays,
	PartialBenefitPaymentIndicator,
	Overpayment
from #InsertWeeklySummaryValuesRecords

--insert into #WeeklySummaryValues
--select max(#WeeklySummaryValuesLessThanOneWeek.WeeklySummaryID) as WeeklySummaryID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID,
--	#MultiplePaymentsInWeekDetail.DatesBeginDate,
--	#MultiplePaymentsInWeekDetail.DatesEndDate,
--	sum(#WeeklySummaryValuesLessThanOneWeek.GrossWeeklyBenefit) as GrossWeeklyBenefit,
--	sum(#WeeklySummaryValuesLessThanOneWeek.WeeklyOffset) as WeeklyOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.WeeklyOffsetAndReductions) as WeeklyOffsetAndReductions,
--	sum(#WeeklySummaryValuesLessThanOneWeek.NetBenefitAmount) as NetBenefitAmount,
--	sum(#WeeklySummaryValuesLessThanOneWeek.CheckAmount) as CheckAmount,
--	sum(#WeeklySummaryValuesLessThanOneWeek.WorkersCompOffset) as WorkersCompOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.SSDIOffset) as SSDIOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.StateDisabilityOffset) as StateDisabilityOffset,
--	sum(#WeeklySummaryValuesLessThanOneWeek.ThirdPartySettlement) as ThirdPartySettlement,
--	sum(#WeeklySummaryValuesLessThanOneWeek.MotorVehicleSettlement) as MotorVehicleSettlement,
--	#WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodBeginDate,
--	#WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodEndDate,
--	sum(#WeeklySummaryValuesLessThanOneWeek.TotalDays) as TotalDays,
--	sum(#WeeklySummaryValuesLessThanOneWeek.DaysInIndexWeek) as DaysInIndexWeek,
--	sum(#WeeklySummaryValuesLessThanOneWeek.NonPayableDays) as NonPayableDays,
--	#WeeklySummaryValuesLessThanOneWeek.PartialBenefitPaymentIndicator
--from #MultiplePaymentsInWeekDetail
--	inner join #WeeklySummaryValuesLessThanOneWeek
--		on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
--			or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
--group by #WeeklySummaryValuesLessThanOneWeek.ClaimID,
--	#WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID,
--	#MultiplePaymentsInWeekDetail.DatesBeginDate,
--	#MultiplePaymentsInWeekDetail.DatesEndDate,
--	#WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodBeginDate,
--	#WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodEndDate,
--	#WeeklySummaryValuesLessThanOneWeek.PartialBenefitPaymentIndicator

delete
from #WeeklySummaryValues
where exists (select *
				from #MultiplePaymentsInWeekDetail
					inner join #WeeklySummaryValuesLessThanOneWeek
						on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
							or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
				where #WeeklySummaryValues.IdentityID = #WeeklySummaryValuesLessThanOneWeek.OriginalIdentityID
					or #WeeklySummaryValues.IdentityID = #WeeklySummaryValuesLessThanOneWeek.OriginalIdentityID)

update valuesNonPayableEmpty
set NonPayableDays = 0 - valuesNonPayablePopulated.TotalDays,
	DaysInIndexWeek = valuesNonPayableEmpty.DaysInIndexWeek - valuesNonPayablePopulated.DaysInIndexWeek
	,
	NonPayablePeriodBeginDate = valuesNonPayablePopulated.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = valuesNonPayablePopulated.NonPayablePeriodEndDate

from #WeeklySummaryValues valuesNonPayableEmpty
	inner join #WeeklySummaryValues valuesNonPayablePopulated
		on valuesNonPayableEmpty.ClaimID = valuesNonPayablePopulated.ClaimID
			and valuesNonPayableEmpty.ClaimPaymentID = valuesNonPayablePopulated.ClaimPaymentID
			and valuesNonPayableEmpty.Overpayment = valuesNonPayablePopulated.Overpayment
			and valuesNonPayableEmpty.PaymentBeginDate <= valuesNonPayablePopulated.PaymentBeginDate
			and valuesNonPayableEmpty.PaymentEndDate >= valuesNonPayablePopulated.PaymentEndDate
			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
			and datediff(dd,valuesNonPayablePopulated.NonPayablePeriodBeginDate,valuesNonPayablePopulated.NonPayablePeriodEndDate) < 7
--			and valuesNonPayablePopulated.TotalDays < 7 -- lsh 5/10/17 - Replaced commented line with one above.
where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null



--update valuesNonPayableEmpty
--set NonPayableDays = 0 - valuesNonPayablePopulated.DaysInIndexWeek,
--	DaysInIndexWeek = valuesNonPayableEmpty.DaysInIndexWeek - valuesNonPayablePopulated.DaysInIndexWeek
--from #WeeklySummaryValues valuesNonPayableEmpty
--	inner join #WeeklySummaryValues valuesNonPayablePopulated
--		on valuesNonPayableEmpty.ClaimID = valuesNonPayablePopulated.ClaimID
--			and valuesNonPayableEmpty.ClaimPaymentID = valuesNonPayablePopulated.ClaimPaymentID
--			and valuesNonPayableEmpty.PaymentBeginDate = valuesNonPayablePopulated.PaymentBeginDate
--			and valuesNonPayableEmpty.PaymentEndDate = valuesNonPayablePopulated.PaymentEndDate
--			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
--			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
--where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
--	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null

--create table #NonPayableDaysDetail
--(
--	ClaimID			int,
--	ClaimPaymentID	int,
--	NonPayableDays	int
--)

--create table #NonPayableDistinctDates
--(
--	ClaimID			int,
--	ClaimPaymentID	int,
--	NonPayablePeriodBeginDate	datetime,
--	NonPayablePeriodEndDate		datetime,
--	NonPayableDays	int
--)

--insert into #NonPayableDistinctDates
--select distinct ClaimID
--	,ClaimPaymentID
--	,NonPayablePeriodBeginDate
--	,NonPayablePeriodEndDate
--	,NonPayableDays
--from #WeeklySummaryValues
--where NonPayableDays != 0


--insert into #NonPayableDaysDetail
--select ClaimID
--	,ClaimPaymentID
--	,min(NonPayableDays) as NonPayableDays
--from #NonPayableDistinctDates
--group by ClaimID
--	,ClaimPaymentID

--update #WeeklySummaryValues
--set TotalDays = #WeeklySummaryValues.TotalDays + #NonPayableDaysDetail.NonPayableDays 
--from #NonPayableDaysDetail
--where #WeeklySummaryValues.ClaimID = #NonPayableDaysDetail.ClaimID
--and #WeeklySummaryValues.ClaimPaymentID = #NonPayableDaysDetail.ClaimPaymentID



/* new 2/22/17 */
update #WeeklySummaryValues
set NonPayableDays = datediff(dd,case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end,
								case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end
								) - 1

where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null

--update #WeeklySummaryValues
--set NonPayableDays = datediff(dd,NonPayablePeriodEndDate,NonPayablePeriodBeginDate) - 1  
--where NonPayablePeriodBeginDate is not null
--and NonPayablePeriodEndDate is not null

update #WeeklySummaryValues
set DaysInIndexWeek = datediff(dd,PaymentBeginDate,PaymentEndDate)  + 1

--update #WeeklySummaryValues
--set TotalDays = datediff(dd,#WeeklyAmountsSummary.ComponentBeginDate,#WeeklyAmountsSummary.ComponentEndDate) + 1
--from #WeeklyAmountsSummary
--where #WeeklySummaryValues.WeeklySummaryID = #WeeklyAmountsSummary.IdentityID


--update #WeeklySummaryValues
--set TotalDays = TotalDays - datediff(dd,nonPay.NonPayablePeriodBeginDate,
--								case
--									when nonPay.NonPayablePeriodEndDate <= orig.ComponentEndDate
--										then nonPay.NonPayablePeriodEndDate
--									else
--										orig.ComponentEndDate
--								end) - 1
--from #WeeklyAmountsSummary nonPay
--	,#WeeklyAmountsSummary orig
--where #WeeklySummaryValues.ClaimID = nonPay.ClaimID
--and #WeeklySummaryValues.ClaimPaymentID = nonPay.ClaimPaymentID
--and #WeeklySummaryValues.WeeklySummaryID = orig.IdentityID
--and nonPay.NonPayablePeriodBeginDate is not null
--and nonPay.NonPayablePeriodEndDate is not null
--and orig.ComponentBeginDate <= nonPay.NonPayablePeriodBeginDate
--and orig.ComponentBeginDate >= nonPay.NonPayablePeriodBeginDate
--and nonPay.NonPayablePeriodBeginDate is not null
--and nonPay.NonPayablePeriodEndDate is not null

update #WeeklySummaryValues
set DaysInIndexWeek = DaysInIndexWeek + NonPayableDays


create table #TotalDaysByWeeklySummaryID
(
	ClaimID			int,
	ClaimPaymentID	int,
	WeeklySummaryID	int,
	TotalDays		int,
	Overpayment		bit
)

insert into #TotalDaysByWeeklySummaryID
select ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	sum(DaysInIndexWeek) as TotalDays,
	Overpayment
from #WeeklySummaryValues
group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	Overpayment

update #WeeklySummaryValues
set TotalDays = #TotalDaysByWeeklySummaryID.TotalDays
from #TotalDaysByWeeklySummaryID
where #WeeklySummaryValues.ClaimID = #TotalDaysByWeeklySummaryID.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #TotalDaysByWeeklySummaryID.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #TotalDaysByWeeklySummaryID.Overpayment
and #WeeklySummaryValues.WeeklySummaryID = #TotalDaysByWeeklySummaryID.WeeklySummaryID




create table #DuplicateRecordsWithZeroAmounts
(
	ClaimID			int,
	ClaimPaymentID	int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	Overpayment		bit
)

insert into #DuplicateRecordsWithZeroAmounts
select valuesNonPayableEmpty.ClaimID ,
	valuesNonPayableEmpty.ClaimPaymentID ,
	valuesNonPayableEmpty.PaymentBeginDate ,
	valuesNonPayableEmpty.PaymentEndDate,
	valuesNonPayableEmpty.Overpayment
from #WeeklySummaryValues valuesNonPayableEmpty
	inner join #WeeklySummaryValues valuesNonPayablePopulated
		on valuesNonPayableEmpty.ClaimID = valuesNonPayablePopulated.ClaimID
			and valuesNonPayableEmpty.ClaimPaymentID = valuesNonPayablePopulated.ClaimPaymentID
			and valuesNonPayableEmpty.Overpayment = valuesNonPayablePopulated.Overpayment
			and valuesNonPayableEmpty.PaymentBeginDate = valuesNonPayablePopulated.PaymentBeginDate
			and valuesNonPayableEmpty.PaymentEndDate = valuesNonPayablePopulated.PaymentEndDate
			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null
	and ((valuesNonPayableEmpty.CheckAmount = 0
		and valuesNonPayableEmpty.GrossWeeklyBenefit = 0
		and valuesNonPayableEmpty.MotorVehicleSettlement = 0
		and valuesNonPayableEmpty.NetBenefitAmount = 0
		and valuesNonPayableEmpty.SSDIOffset = 0
		and valuesNonPayableEmpty.StateDisabilityOffset = 0
		and valuesNonPayableEmpty.ThirdPartySettlement = 0
		and valuesNonPayableEmpty.WorkersCompOffset = 0
		)
		or valuesNonPayableEmpty.DaysInIndexWeek = 0
	)

update #WeeklySummaryValues
set GrossWeeklyBenefit = GrossWeeklyBenefit * DaysInIndexWeek / TotalDays
	,WeeklyOffset = WeeklyOffset * DaysInIndexWeek / TotalDays
	,WeeklyOffsetAndReductions = WeeklyOffsetAndReductions * DaysInIndexWeek / TotalDays
	,NetBenefitAmount = NetBenefitAmount * DaysInIndexWeek / TotalDays
	,CheckAmount = CheckAmount * DaysInIndexWeek / TotalDays
	,WorkersCompOffset = WorkersCompOffset * DaysInIndexWeek / TotalDays
	,SSDIOffset = SSDIOffset * DaysInIndexWeek / TotalDays
	,StateDisabilityOffset = StateDisabilityOffset * DaysInIndexWeek / TotalDays
	,ThirdPartySettlement = ThirdPartySettlement * DaysInIndexWeek / TotalDays
	,MotorVehicleSettlement = MotorVehicleSettlement * DaysInIndexWeek / TotalDays
where TotalDays != 0


insert into #WeeklySummaryValueTotals
select ClaimID,
	ClaimPaymentID,
	sum(GrossWeeklyBenefit) as GrossWeeklyBenefit,
	sum(WeeklyOffset) as WeeklyOffset,
	sum(WeeklyOffsetAndReductions) as WeeklyOffsetAndReductions,
	sum(NetBenefitAmount) as NetBenefitAmount,
	sum(CheckAmount) as CheckAmount,
	sum(WorkersCompOffset) as WorkersCompOffset,
	sum(SSDIOffset) as SSDIOffset,
	sum(StateDisabilityOffset) as StateDisabilityOffset,
	sum(ThirdPartySettlement) as ThirdPartySettlement,
	sum(MotorVehicleSettlement) as MotorVehicleSettlement,
	Overpayment
from #WeeklySummaryValues
group by ClaimID,
	ClaimPaymentID,
	Overpayment

insert into #WeeklySummaryTotalsByClaimIDAndClaimPaymentID
select ClaimID,
	ClaimPaymentID,
	sum(GrossWeeklyBenefit) as GrossWeeklyBenefit,
	sum(WeeklyOffset) as WeeklyOffset,
	sum(WeeklyOffsetAndReductions) as WeeklyOffsetAndReductions,
	sum(NetBenefitAmount) as NetBenefitAmount,
	sum(CheckAmount) as CheckAmount,
	sum(WorkersCompOffset) as WorkersCompOffset,
	sum(SSDIOffset) as SSDIOffset,
	sum(StateDisabilityOffset) as StateDisabilityOffset,
	sum(ThirdPartySettlement) as ThirdPartySettlement,
	sum(MotorVehicleSettlement) as MotorVehicleSettlement,
	Overpayment
from #WeeklyAmountsSummary
group by ClaimID,
	ClaimPaymentID,
	Overpayment



insert into #WeeklySummaryValueDifferences
select s.ClaimID,
	s.ClaimPaymentID,
	s.GrossWeeklyBenefit,
	t.GrossWeeklyBenefit,
	s.WeeklyOffset,
	t.WeeklyOffset,
	s.WeeklyOffsetAndReductions,
	t.WeeklyOffsetAndReductions,
	s.NetBenefitAmount,
	t.NetBenefitAmount,
	s.CheckAmount,
	t.CheckAmount,
	s.WorkersCompOffset,
	t.WorkersCompOffset,
	s.SSDIOffset,
	t.SSDIOffset,
	s.StateDisabilityOffset,
	t.StateDisabilityOffset,
	s.ThirdPartySettlement,
	t.ThirdPartySettlement,
	s.MotorVehicleSettlement,
	t.MotorVehicleSettlement,
	s.Overpayment
from #WeeklySummaryTotalsByClaimIDAndClaimPaymentID s
	inner join #WeeklySummaryValueTotals t
		on s.ClaimID = t.ClaimID
			and s.ClaimPaymentID = t.ClaimPaymentID
			and s.Overpayment = t.Overpayment
where (s.GrossWeeklyBenefit != t.GrossWeeklyBenefit
		or s.CheckAmount != t.CheckAmount
		or s.MotorVehicleSettlement != t.MotorVehicleSettlement
		or s.NetBenefitAmount != t.NetBenefitAmount
		or s.SSDIOffset != t.SSDIOffset
		or s.StateDisabilityOffset != t.StateDisabilityOffset
		or s.ThirdPartySettlement != t.ThirdPartySettlement
		or s.WeeklyOffset != t.WeeklyOffset
		or s.WeeklyOffsetAndReductions != t.WeeklyOffsetAndReductions
		or s.WorkersCompOffset != t.WorkersCompOffset)


update #WeeklySummaryValues
set GrossWeeklyBenefit = #WeeklySummaryValues.GrossWeeklyBenefit + (#WeeklySummaryValueDifferences.GrossWeeklyBenefitOriginal - #WeeklySummaryValueDifferences.GrossWeeklyBenefit)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.GrossWeeklyBenefit != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.GrossWeeklyBenefit != 0
										)

update #WeeklySummaryValues
set WeeklyOffset = #WeeklySummaryValues.WeeklyOffset + (#WeeklySummaryValueDifferences.WeeklyOffsetOriginal - #WeeklySummaryValueDifferences.WeeklyOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.WeeklyOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.WeeklyOffset != 0
										)

update #WeeklySummaryValues
set WeeklyOffsetAndReductions = #WeeklySummaryValues.WeeklyOffsetAndReductions + (#WeeklySummaryValueDifferences.WeeklyOffsetAndReductionsOriginal - #WeeklySummaryValueDifferences.WeeklyOffsetAndReductions)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.WeeklyOffsetAndReductions != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.WeeklyOffsetAndReductions != 0
										)


update #WeeklySummaryValues
set NetBenefitAmount = #WeeklySummaryValues.NetBenefitAmount + (#WeeklySummaryValueDifferences.NetBenefitAmountOriginal - #WeeklySummaryValueDifferences.NetBenefitAmount)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.NetBenefitAmount != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.NetBenefitAmount != 0
										)

update #WeeklySummaryValues
set CheckAmount = #WeeklySummaryValues.CheckAmount + (#WeeklySummaryValueDifferences.CheckAmountOriginal - #WeeklySummaryValueDifferences.CheckAmount)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.CheckAmount != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.CheckAmount != 0
										)

update #WeeklySummaryValues
set WorkersCompOffset = #WeeklySummaryValues.WorkersCompOffset + (#WeeklySummaryValueDifferences.WorkersCompOffsetOriginal - #WeeklySummaryValueDifferences.WorkersCompOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.WorkersCompOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.WorkersCompOffset != 0
										)

update #WeeklySummaryValues
set SSDIOffset = #WeeklySummaryValues.SSDIOffset + (#WeeklySummaryValueDifferences.SSDIOffsetOriginal - #WeeklySummaryValueDifferences.SSDIOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.SSDIOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.SSDIOffset != 0
										)

update #WeeklySummaryValues
set StateDisabilityOffset = #WeeklySummaryValues.StateDisabilityOffset + (#WeeklySummaryValueDifferences.StateDisabilityOffsetOriginal - #WeeklySummaryValueDifferences.StateDisabilityOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.StateDisabilityOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.StateDisabilityOffset != 0
										)

update #WeeklySummaryValues
set ThirdPartySettlement = #WeeklySummaryValues.ThirdPartySettlement + (#WeeklySummaryValueDifferences.ThirdPartySettlementOriginal - #WeeklySummaryValueDifferences.ThirdPartySettlement)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.ThirdPartySettlement != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.ThirdPartySettlement != 0
										)

update #WeeklySummaryValues
set MotorVehicleSettlement = #WeeklySummaryValues.MotorVehicleSettlement + (#WeeklySummaryValueDifferences.MotorVehicleSettlement - #WeeklySummaryValueDifferences.MotorVehicleSettlement)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.Overpayment = #WeeklySummaryValueDifferences.Overpayment
and #WeeklySummaryValues.MotorVehicleSettlement != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.Overpayment = sumValues2.Overpayment
											and sumValues2.MotorVehicleSettlement != 0
										)

update #WeeklySummaryValues
set GrossWeeklyBenefit = GrossWeeklyBenefit 
	+ (CheckAmount - 
		(GrossWeeklyBenefit - 
			(WorkersCompOffset 
				+ SSDIOffset 
				+ StateDisabilityOffset 
				+ ThirdPartySettlement 
				+ MotorVehicleSettlement
			)
		)
	)


insert into #WeeklySummaryValuesSummaryTotals
select ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	sum(GrossWeeklyBenefit) as GrossWeeklyBenefit,
	sum(WeeklyOffset) as WeeklyOffset,
	sum(WeeklyOffsetAndReductions) as WeeklyOffsetAndReductions,
	sum(NetBenefitAmount) as NetBenefitAmount,
	sum(CheckAmount) as CheckAmount,
	sum(WorkersCompOffset) as WorkersCompOffset,
	sum(SSDIOffset) as SSDIOffset,
	sum(StateDisabilityOffset) as StateDisabilityOffset,
	sum(ThirdPartySettlement) as ThirdPartySettlement,
	sum(MotorVehicleSettlement) as MotorVehicleSettlement,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	PartialBenefitPaymentIndicator,
	Overpayment
from #WeeklySummaryValues
group by ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	PartialBenefitPaymentIndicator,
	Overpayment


delete
from #WeeklySummaryValuesSummaryTotals
where GrossWeeklyBenefit = 0
	and WeeklyOffset = 0
	and WeeklyOffsetAndReductions = 0
	and NetBenefitAmount = 0
	and CheckAmount = 0
	and WorkersCompOffset = 0
	and SSDIOffset = 0
	and StateDisabilityOffset = 0
	and ThirdPartySettlement = 0
	and MotorVehicleSettlement = 0
	and NonPayablePeriodBeginDate is not null
	and NonPayablePeriodEndDate is not null

update #WeeklySummaryValuesSummaryTotals
set NonPayablePeriodBeginDate = PaymentBeginDate
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodBeginDate < PaymentBeginDate

update #WeeklySummaryValuesSummaryTotals
set NonPayablePeriodEndDate = PaymentEndDate
where NonPayablePeriodEndDate is not null
and NonPayablePeriodEndDate > PaymentEndDate


insert into #WeeklySummaryValueStrings
select ClaimID,
	ClaimPaymentID
	,REPLACE(CONVERT(varchar(10), PaymentBeginDate, 110),'-','') as PaymentBeginDate
	,REPLACE(CONVERT(varchar(10), PaymentEndDate, 110),'-','') as PaymentEndDate
	,ltrim(rtrim(str(GrossWeeklyBenefit,11,2)))
	,ltrim(rtrim(str(WeeklyOffset,11,2)))
	,ltrim(rtrim(str(WeeklyOffsetAndReductions,11,2)))
	,ltrim(rtrim(str(NetBenefitAmount,11,2)))
	,ltrim(rtrim(str(CheckAmount,11,2)))
	,ltrim(rtrim(str(WorkersCompOffset,11,2)))
	,ltrim(rtrim(str(SSDIOffset,11,2)))
	,ltrim(rtrim(str(StateDisabilityOffset,11,2)))
	,ltrim(rtrim(str(ThirdPartySettlement,11,2)))
	,ltrim(rtrim(str(MotorVehicleSettlement,11,2)))
	,REPLACE(CONVERT(varchar(10), NonPayablePeriodBeginDate, 110),'-','') as NonPayablePeriodBeginDate
	,REPLACE(CONVERT(varchar(10), NonPayablePeriodEndDate, 110),'-','') as NonPayablePeriodEndDate
	,case
		when PartialBenefitPaymentIndicator = 1
			then 'Y'
		else
			'N'
	end
from #WeeklySummaryValuesSummaryTotals
where not exists (select *
				from #DuplicateRecordsWithZeroAmounts
				where #WeeklySummaryValuesSummaryTotals.ClaimID = #DuplicateRecordsWithZeroAmounts.ClaimID
					and #WeeklySummaryValuesSummaryTotals.ClaimPaymentID = #DuplicateRecordsWithZeroAmounts.ClaimPaymentID
					and #WeeklySummaryValuesSummaryTotals.Overpayment = #DuplicateRecordsWithZeroAmounts.Overpayment
					and #WeeklySummaryValuesSummaryTotals.PaymentBeginDate = #DuplicateRecordsWithZeroAmounts.PaymentBeginDate
					and #WeeklySummaryValuesSummaryTotals.PaymentEndDate = #DuplicateRecordsWithZeroAmounts.PaymentEndDate
					and #WeeklySummaryValuesSummaryTotals.NonPayablePeriodBeginDate is null
					and #WeeklySummaryValuesSummaryTotals.NonPayablePeriodEndDate is null)

                      
INSERT INTO  DataIOGeneric_231                       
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
 Field11,                      
 Field12,                      
 Field13,                      
 Field14,                      
 Field15,                      
 Field16,                      
 Field17,                     
 Field18,                      
 Field19,                     
 Field20,
 Field21,
 Field22,
 Field23,
 Field24,
 Field25,
 Field26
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
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0
		then R8.EmployeeIdentifier
	else
		ltrim(rtrim(CLI.EmployeeID))
 end +'-'
	+ #WeeklySummaryValueStrings.PaymentBeginDate 
	+ '-'+#WeeklySummaryValueStrings.PaymentEndDate
	+ '-'+isnull(#WeeklySummaryValueStrings.NonPayablePeriodBeginDate,'')
	+ '-'+isnull(#WeeklySummaryValueStrings.NonPayablePeriodEndDate,''),       -- KeyField3                      
 'D',           -- Field1 -- RecordType                      
 REPLACE(MEM.SSN,'-',''),            -- Field2 -- SSN                      
 case
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0
		then R8.EmployeeIdentifier
	else
		ltrim(rtrim(CLI.EmployeeID))
 end,   -- Field3   -- EmployeeID
-- ltrim(rtrim(isnull(CLI.EmployeeID,R8.EmployeeIdentifier))),               -- Field3   -- EmployeeID
 convert(varchar(25),ltrim(rtrim(MEM.NameLast))), -- field4 -- Last Name
 convert(varchar(15),ltrim(rtrim(MEM.NameFirst))), -- field5 -- First Name
 convert(int,RIGHT(IA.DivisionID,4)),                             -- Field6   -- Division Number                  
 REPLACE(CONVERT(varchar(10), CI.LastWorkDate, 110),'-',''),                 -- Field7   -- DateLastWorked                  
 REPLACE(CONVERT(varchar(10), CI.DisabilityBeginDate, 110),'-',''),                  -- Field8 -- Date of Disability                     
 REPLACE(CONVERT(varchar(10), DATEADD(DAY,1,isnull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 110),'-',''),                 -- Field9 -- Benefit Begin Date                     
 REPLACE(CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 110),'-',''),                -- Field10 -- Certified Through Date                      
 M.OCICurrentStatus, -- Field11 - Current Claim Status 
 M.OCIStatusReason, -- Field12            -- Claim Status Reason            
 #WeeklySummaryValueStrings.PaymentBeginDate,                 -- Field13 -- Payment Begin Date
 #WeeklySummaryValueStrings.PaymentEndDate,                 -- Field14  -- Payment end Date                   
	#WeeklySummaryValueStrings.GrossWeeklyBenefit , -- Field15 - Gross Check Amount
	#WeeklySummaryValueStrings.WorkersCompOffset , -- Field16 - WC Offset
	#WeeklySummaryValueStrings.SSDIOffset , -- Field17 
	#WeeklySummaryValueStrings.StateDisabilityOffset , -- Field18
	#WeeklySummaryValueStrings.ThirdPartySettlement , -- Field19
	#WeeklySummaryValueStrings.MotorVehicleSettlement , -- Field20
	#WeeklySummaryValueStrings.NonPayablePeriodBeginDate , -- Field21
	#WeeklySummaryValueStrings.NonPayablePeriodEndDate , -- Field22
	#WeeklySummaryValueStrings.NetBenefitAmount , -- Field23
	#WeeklySummaryValueStrings.CheckAmount  , -- Field24
	 case
		when IP.EligibilityGroupLabelCode in ('001','006','007')
			then null
		when IP.EligibilityGroupLabelCode in ('004','005','008')
			then 1
		when IP.EligibilityGroupLabelCode in ('010','011')
			then 2
	end,  -- Field25 -- Bonding
	#WeeklySummaryValueStrings.PartialBenefitPaymentIndicator -- Field26 - PartialBenefitPaymentIndicator

 FROM                 
 DataIOClaimPayment_231 CP                 
 LEFT JOIN DataIOMember_231 MEM                      
  ON  CP.MemberID = MEM.MemberID AND MEM.mapJobID =@intJobID                
 INNER JOIN  DataIOClaimantInfo_231 CI                        
  ON  CP.ClaimID = CI.ClaimID  AND CI.mapJobID=@intJobID                        
INNER JOIN DataIOInsuredClaimInfo_231 CLI
	ON CLI.mapJobID = CP.mapJobID
	AND CLI.ClaimID = CP.ClaimID
 INNER JOIN DataIOIndividualAgreement_231 IA                          
  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID                       
		and IA.PayGroupID = @PayGroup		  
 INNER JOIN  DataIOSTDClaimCoverage_231 STD                        
  ON  CP.ClaimID = STD.ClaimID  AND STD.mapJobID =@intJobID                
 INNER JOIN DataIOClaimStatus_231 CS            
  ON CP.ClaimID = CS.ClaimID            
  AND CP.mapJobID = CS.mapJobID        
  inner join DataIOIndividualPlan_231 IP
	on CP.ClaimID = IP.ClaimID
		and CP.mapJobID = IP.mapJobID
	inner join DataIOClaimPaymentStatus_231 CPS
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
 LEFT JOIN tcsIndividualInfo_231 ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.TaxpayerID  
		AND MEM.mapJobID = ELIG.mapJobID       
		and ELIG.WarehouseActionCode <> 'D'         
LEFT JOIN dwMapRecord8_231 R8                    
   ON  R8.EmployeeIdentifier = ELIG.EmployeeId  
	AND R8.mapJobID = ELIG.mapJobID                  
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      

                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                      
                      
                      
                      
/******************************************************************                        
  Trailer Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Trailer Record Mapping'                         
                      
                      
INSERT INTO DataIOGeneric_231 (                      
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
                       
       
drop table #WeeklyAmounts
drop table #WeeklyAmountsSummary
drop table #WeeklySummaryValues
drop table #InsertWeeklySummaryValuesRecords
drop table #WeeklySummaryValuesLessThanOneWeek
drop table #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
drop table #WeeklySummaryValuesSummaryTotals
drop table #WeeklySummaryValueTotals
drop table #WeeklySummaryTotalsByClaimIDAndClaimPaymentID
drop table #WeeklySummaryValueDifferences
drop table #WeeklySummaryValueStrings
drop table #Dates
drop table #OriginalNonPayableIdentityIDs
drop table #MultiplePaymentsInWeekDetail
drop table #MultiplePaymentPossibilities
drop table #MultiplePaymentPossibilitiesPartialVsWholeWeeks
drop table #SpecialNonPayableDates
drop table #TotalDaysByWeeklySummaryID
drop table #DuplicateRecordsWithZeroAmounts
                      
                        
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
