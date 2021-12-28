CREATE PROCEDURE [STAGE].[sp_JobLogic_McGrawHill_Payroll]  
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
  
Authors : Larry Huse 09/08/2017 - QC #207631
     
History : Gopala     08/01/2018 - TASK0263555 the PER or partial earnings reduction needs to show in the gross benefit amount 
				  as it is an earnings reduction of the benefit to get to the gross amount payable, today it is 
				  showing up in the "all other deductions" bucket, which is incorrect. 
				  
	  Gopala     09/01/2018 - TASK0276250 - Modified the join to be more consistent.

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
declare @intArchiveLoadLogID int

declare @TCSJobNumber int = 5243
  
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
	SET @dteBeginDate =   DATEADD(Day,-8,@dteCurrentDate)   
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

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)


DELETE 
FROM ArchiveDataIOOverpaymentDetail 
WHERE mapJobId=@intJobID 
AND mapDirectionFlag=0

INSERT INTO ArchiveDataIOOverpaymentDetail 
SELECT * 
FROM ArchiveDataIOOverpaymentDetailHistory 
WHERE mapJobId=@intJobID 
AND mapDirectionFlag=0 
and maparchivebeginlogid <= @intArchiveLoadLogID
and maparchiveendlogid >= @intArchiveLoadLogID

/******************************************************************
		Create Record 8 List
		*******************************************************************/
		Set @varLogMsg = 'Create Record 8 List'

		Select
			H.taxpayeridentifier,
			H.EmployeeIdentifier,
			DepartmentCode
		Into #Record8
		From dwMapRecord8 H
		Where	H.mapJobID = @intjobid

		Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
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
	PaymentDetailBeginDate datetime,
	PaymentDetailEndDate datetime,
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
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
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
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
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int
);		                


create table #InsertWeeklySummaryValuesRecords
(
	IdentityID			int identity(1,1),
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int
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
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int
);           

create table #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
(
	IdentityID			int identity(1,1),
	ClaimID				int,
	ClaimPaymentID		int,
	RecordCount			int
);           

create table #WeeklySummaryValuesSummaryTotals
(
	IdentityID			int identity(1,1),
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime
);           

create table #WeeklySummaryValueTotals
(
	ClaimID				int,
	ClaimPaymentID		int,
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255)
);           

create table #WeeklySummaryTotalsByClaimIDAndClaimPaymentID
(
	ClaimID				int,
	ClaimPaymentID		int,
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithhold			decimal(15,2),
	Premed			decimal(15,2),
	HLTH			decimal(15,2),
	Payded			decimal(15,2),
	Prefsh			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelif			decimal(15,2),
	Premc			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255)

);           

create table #WeeklySummaryValueDifferences
(
	ClaimID				int,
	ClaimPaymentID		int,
	GrossPaymentAmountOriginal	decimal(15,2),
	GrossPaymentAmount	decimal(15,2),
	OverPaymentAmountOriginal	decimal(15,2),
	OverPaymentAmount	decimal(15,2),
	WCOffsetOriginal			decimal(15,2),
	WCOffset			decimal(15,2),
	SSDIOffsetOriginal			decimal(15,2),
	SSDIOffset			decimal(15,2),
	StateOffsetOriginal			decimal(15,2),
	StateOffset			decimal(15,2),
	ThirdPartyOriginal			decimal(15,2),
	ThirdParty			decimal(15,2),
	MotorVehicleOriginal			decimal(15,2),
	MotorVehicle			decimal(15,2),
	AllOtherOffsetOriginal			decimal(15,2),
	AllOtherOffset			decimal(15,2),
	MedicareTaxOriginal			decimal(15,2),
	MedicareTax			decimal(15,2),
	EmployeeSSTaxOriginal			decimal(15,2),
	EmployeeSSTax			decimal(15,2),
	FedWithholdOriginal			decimal(15,2),
	FedWithhold			decimal(15,2),
	StateWithholdOriginal			decimal(15,2),
	StateWithhold			decimal(15,2),
	PremedOriginal			decimal(15,2),
	Premed			decimal(15,2),
	HLTHOriginal			decimal(15,2),
	HLTH			decimal(15,2),
	PaydedOriginal			decimal(15,2),
	Payded			decimal(15,2),
	PrefshOriginal			decimal(15,2),
	Prefsh			decimal(15,2),
	PrefsdOriginal			decimal(15,2),
	Prefsd			decimal(15,2),
	GSelifOriginal			decimal(15,2),
	GSelif			decimal(15,2),
	PremcOriginal			decimal(15,2),
	Premc			decimal(15,2),
	Lp401kOriginal			decimal(15,2),
	Lp401k			decimal(15,2),
	AllOtherDedOriginal		decimal(15,2),
	AllOtherDed		decimal(15,2),
	PreTaxDedOriginal		decimal(15,2),
	PreTaxDed		decimal(15,2),
	PostTaxDedOriginal		decimal(15,2),
	PostTaxDed		decimal(15,2),
	CheckAmountOriginal		decimal(15,2),
	CheckAmount		decimal(15,2),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255)


);      


create table #WeeklySummaryValueStrings
(
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	varchar(255),
	PaymentEndDate		varchar(255),
	GrossPaymentAmount	varchar(255),
	OverPaymentAmount	varchar(255),
	WCOffset	varchar(255),
	SSDIOffset			varchar(255),
	StateOffset			varchar(255),
	ThirdParty			varchar(255),
	MotorVehicle			varchar(255),
	AllOtherOffset			varchar(255),
	MedicareTax			varchar(255),
	EmployeeSSTax			varchar(255),
	FedWithhold			varchar(255),
	StateWithhold			varchar(255),
	Premed			varchar(255),
	HLTH			varchar(255),
	Payded			varchar(255),
	Prefsh			varchar(255),
	Prefsd			varchar(255),
	GSelif			varchar(255),
	Premc			varchar(255),
	Lp401k			varchar(255),
	AllOtherDed		varchar(255),
	PreTaxDed		varchar(255),
	PostTaxDed		varchar(255),
	CheckAmount		varchar(255),
	NetCheckBenefit		varchar(255),
	BatchCycleDate	datetime,
	ClaimPaymentStatusCode varchar(255),
	NonPayablePeriodBeginDate	varchar(255),
	NonPayablePeriodEndDate		varchar(255)
);           
                        
                
insert into #WeeklyAmounts
SELECT distinct                   
CP.MemberID,                    
 CP.ClaimID,                        
 CP.ClaimPaymentID,                 
case
	when COMP.ComponentAmount <= 0
		then CP.PaymentPeriodBeginDate
	when COMP.BeginDate >= CP.PaymentPeriodBeginDate
		then COMP.BeginDate
	else
		CP.PaymentPeriodBeginDate
end as BeginDate,
case
	when COMP.ComponentAmount <= 0
		then CP.PaymentPeriodEndDate
	when COMP.EndDate < CP.PaymentPeriodBeginDate
		then CP.PaymentPeriodEndDate
	when COMP.EndDate <= CP.PaymentPeriodEndDate
		then COMP.EndDate
	else
		CP.PaymentPeriodEndDate
end as EndDate,
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),                           
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),    
 COMP.BeginDate,
 COMP.EndDate,
 CASE   --GrossPaymentAmount                                          
 WHEN COMPRef.ComponentCode in ('BB','PBB','RBB','MIN','PER')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as GrossPaymentAmount,                                
 CASE   --Overpayment amount                                          
 WHEN COMPRef.ComponentCode in ('OVPR') then --  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as OverpaymentAmount,                                
 CASE   --WCOffset amount                                          
 WHEN COMPRef.ComponentCode in ('WCP','WCT','ESTWC')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as WCOffset,                                
 CASE   --SSDIOffset amount                                          
 WHEN COMPRef.ComponentCode in ('ETSS','FSS','PSS')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as SSDIOffset,                                
 CASE   --StateOffset amount                                          
 WHEN COMPRef.ComponentCode in ('ESTSD','SD','EO')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as StateOffset,                                
 CASE   --ThirdParty amount                                          
 WHEN COMPRef.ComponentCode in ('3RDPTY')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as ThirdParty,                                
 CASE   --MotorVehicle amount                                          
 WHEN COMPRef.ComponentCode in ('AUTOLB','NOF')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as MotorVehicle,                                
 CASE   --AllOtherOffset amount                                          
 WHEN COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('WCP','WCT','ESTWC','ETSS','FSS','PSS','ESTSD','SD','EO','3RDPTY','AUTOLB','NOF')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as AllOtherOffset,                                
 CASE   --MedicareTax amount                                          
 WHEN COMPRef.ComponentCode in ('MDTX') then --  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as MedicareTax,                                
 CASE   --EmployeeSSTax amount                                          
 WHEN COMPRef.ComponentCode in ('SSTX') then --  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as EmployeeSSTax,                                
 CASE   --FedWithhold amount                                          
 WHEN COMPRef.ComponentCode in ('FIT') then --  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as FedWithhold,                                
 CASE   --StateWithhold amount                                          
 WHEN COMPRef.ComponentCode in ('SIT')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as StateWithhold,                                
 CASE   --Premed amount                                          
 WHEN COMPRef.ComponentCode in ('PREMED')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as Premed,                                
 CASE   --HLTH amount                                          
 WHEN COMPRef.ComponentCode in ('HLTH')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as HLTH,                                
 CASE   --Payded amount                                          
 WHEN COMPRef.ComponentCode in ('PREMSC')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as Payded,                                
 CASE   --Prefsh amount                                          
 WHEN COMPRef.ComponentCode in ('PREFSH')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as Prefsh,                                
 CASE   --Prefsd amount                                          
 WHEN COMPRef.ComponentCode in ('PREFSD')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as Prefsd,                                
 CASE   --GSelif amount                                          
 WHEN COMPRef.ComponentCode in ('GSelif')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as GSelif,                                
 CASE   --Premc amount                                          
 WHEN COMPRef.ComponentCode in ('PREMC')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as Premc,                                
 CASE   --LP401K amount                                          
 WHEN COMPRef.ComponentCode in ('LP401K')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as LP401K,   
 case	--AllOtherDed                             
 WHEN isnull(COMPRef.ComponentCategoryCode,'') !='OFF' and COMPRef.ComponentCode not in ('SSTXER') and COMPRef.ComponentCode not in ('BB','PBB','RBB','MIN') and COMPRef.ComponentCode not in ('MDTX','SSTX','FIT','SIT','PREMED','HLTH','PREMSC','PREFSH','PREFSD','GSelif','PREMC','LP401K','PER')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as AllOtherDed,                                

 CASE   --PreTaxDed amount                                          
 WHEN COMPRef.ComponentCode in ('PREMED','PREMSC','PREFSH','PREFSD')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as PreTaxDed,   
 CASE   --PostTaxDed amount                                          
 WHEN COMPRef.ComponentCode in ('HLTH','GSelif','PREMC','LP401K')  AND CP.PaymentPeriodBeginDate <= COMP.BeginDate and CP.PaymentPeriodEndDate >= COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as PostTaxDed,   
 ClaimPaymentAmount
 	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
,
CPS.BatchCycleDate,
CPS.ClaimPaymentStatusCode,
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
			and CPS.ClaimPaymentStatusCode != 'SPND'
			and cps.BatchCycleDate >= @dteBeginDate
			and CPS.BatchCycleDate <= @dteEndDate

			--and CPS.BatchCycleDate >= @dteBeginDate
			--and ((CPS.BatchCycleDate >= dateadd(dd,case
			--						when datepart(dw, @dteCurrentDate) = 2 -- Monday
			--							then -2
			--						else
			--							-1
			--						end, @dteCurrentDate)
			--		and CPS.ClaimPaymentStatusCode not in ('FCOM','RCOM','SCOM','RIS'))
			--	or ((CPS.BatchCycleDate >= @dteBeginDate and CPS.BatchCycleDate <= @dteEndDate)
			--		and CPS.ClaimPaymentStatusCode in ('FCOM','RCOM','SCOM','RIS')))
			--and CPS.BatchCycleDate < @dteCurrentDate
 WHERE                      
  COMP.mapJobID = @intJobID   

  

insert into #WeeklyAmountsSummary
select ClaimID,
	ClaimPaymentID, 
	min(ComponentBeginDate),
	max(ComponentEndDate),
	min(PaymentPeriodBeginDate),
	max(PaymentPeriodEndDate),
	SUM(ISNULL(GrossPaymentAmount,0)) as GrossPaymentAmount,
	SUM(ISNULL(OverPaymentAmount,0)) as OverPaymentAmount,
	SUM(ISNULL(WCOffset,0)) as WCOffset,
	SUM(ISNULL(SSDIOffset,0)) as SSDIOffset,
	SUM(ISNULL(StateOffset,0)) as StateOffset,
	SUM(ISNULL(ThirdParty,0)) as ThirdParty,
	SUM(ISNULL(MotorVehicle,0)) as MotorVehicle,
	SUM(ISNULL(AllOtherOffset,0)) as AllOtherOffset,
	SUM(ISNULL(MedicareTax,0)) as MedicareTax,
	SUM(ISNULL(EmployeeSSTax,0)) as EmployeeSSTax,
	SUM(ISNULL(FedWithhold,0)) as FedWithhold,
	SUM(ISNULL(StateWithhold,0)) as StateWithhold,
	SUM(ISNULL(Premed,0)) as Premed,
	SUM(ISNULL(Hlth,0)) as Hlth,
	SUM(ISNULL(Payded,0)) as Payded,
	SUM(ISNULL(Prefsh,0)) as Prefsh,
	SUM(ISNULL(Prefsd,0)) as Prefsd,
	SUM(ISNULL(GSelif,0)) as GSelif,
	SUM(ISNULL(Premc,0)) as Premc,
	SUM(ISNULL(Lp401k,0)) as Lp401k,
	SUM(ISNULL(AllOtherDed,0)) as AllOtherDed,
	SUM(ISNULL(PreTaxDed,0)) as PreTaxDed,
	SUM(ISNULL(PostTaxDed,0)) as PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate
from #WeeklyAmounts
group by ClaimID,
	ClaimPaymentID, 
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode

delete
from #WeeklyAmountsSummary
where ClaimPaymentStatusCode = 'paid'
and exists (select *
			from #WeeklyAmountsSummary b
			where #WeeklyAmountsSummary.ClaimID = b.ClaimID
				and #WeeklyAmountsSummary.ClaimPaymentID = b.ClaimPaymentID
				and b.ClaimPaymentStatusCode = 'scom')
  
delete
from #WeeklyAmountsSummary
where GrossPaymentAmount = 0
	and OverPaymentAmount = 0
	and WCOffset = 0
	and SSDIOffset = 0
	and StateOffset = 0
	and ThirdParty = 0
	and MotorVehicle = 0
	and AllOtherOffset = 0
	and MedicareTax = 0
	and EmployeeSSTax = 0
	and FedWithhold = 0
	and StateWithhold = 0
	and Premed = 0
	and Hlth = 0
	and Payded = 0
	and Prefsh = 0
	and Prefsd = 0
	and GSelif = 0
	and Premc = 0
	and Lp401k = 0
	and AllOtherDed = 0
	and PreTaxDed = 0
	and PostTaxDed = 0
	and CheckAmount = 0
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



update #WeeklyAmountsSummary
set CheckAmount = 0
where GrossPaymentAmount = 0
	and OverPaymentAmount = 0
	and WCOffset = 0
	and SSDIOffset = 0
	and StateOffset = 0
	and ThirdParty = 0
	and MotorVehicle = 0
	and AllOtherOffset = 0
	and MedicareTax = 0
	and EmployeeSSTax = 0
	and FedWithhold = 0
	and StateWithhold = 0
	and Premed = 0
	and Hlth = 0
	and Payded = 0
	and Prefsh = 0
	and Prefsd = 0
	and GSelif = 0
	and Premc = 0
	and Lp401k = 0
	and AllOtherDed = 0
	and PreTaxDed = 0
	and PostTaxDed = 0
	and NonPayablePeriodBeginDate is not null
	and NonPayablePeriodEndDate is not null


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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), #Dates.EndDate) as DaysInIndexWeek,
	0 as NonPayableDays

from DataIOClaimPayment CP 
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), NonPayablePeriodEndDate) as DaysInIndexWeek,
	0 as NonPayableDays

from DataIOClaimPayment CP 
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), #Dates.EndDate) as DaysInIndexWeek ,
	0 as NonPayableDays

from DataIOClaimPayment CP 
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,NonPayablePeriodBeginDate), NonPayablePeriodEndDate) as DaysInIndexWeek ,
	0 as NonPayableDays

from DataIOClaimPayment CP 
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #Dates.EndDate) as DaysInIndexWeek,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), #WeeklyAmountsSummary.ComponentEndDate) as DaysInIndexWeek,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#Dates.BeginDate), #Dates.EndDate) as DaysInIndexWeek ,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as DaysInIndexWeek ,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as TotalDays, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.ComponentBeginDate), #WeeklyAmountsSummary.ComponentEndDate) as DaysInIndexWeek,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	#Dates.EndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	#Dates.BeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	#Dates.BeginDate as NonPayablePeriodBeginDate,
	#Dates.EndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate as NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate as NonPayablePeriodEndDate, 
	datediff(dd,dateadd(dd,-1,#WeeklyAmountsSummary.NonPayablePeriodBeginDate), #WeeklyAmountsSummary.NonPayablePeriodEndDate) as TotalDays, 
	0 as DaysInIndexWeek,
	0 as NonPayableDays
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


insert into #WeeklySummaryValuesLessThanOneWeek
select IdentityID,
	WeeklySummaryID,
	ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	TotalDays,
	DaysInIndexWeek,
	NonPayableDays
from #WeeklySummaryValues
where DaysInIndexWeek < 7
--and TotalDays = DaysInIndexWeek
and not (GrossPaymentAmount = 0
	and OverPaymentAmount = 0
	and WCOffset = 0
	and SSDIOffset = 0
	and StateOffset = 0
	and ThirdParty = 0
	and MotorVehicle = 0
	and AllOtherOffset = 0
	and MedicareTax = 0
	and EmployeeSSTax = 0
	and FedWithhold = 0
	and StateWithhold = 0
	and Premed = 0
	and Hlth = 0
	and Payded = 0
	and Prefsh = 0
	and Prefsd = 0
	and GSelif = 0
	and Premc = 0
	and Lp401k = 0
	and AllOtherDed = 0
	and PreTaxDed = 0
	and PostTaxDed = 0
	and CheckAmount = 0)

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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	TotalDays,
	DaysInIndexWeek,
	NonPayableDays
from #WeeklySummaryValues
where DaysInIndexWeek = 7
--and TotalDays = DaysInIndexWeek
and not (GrossPaymentAmount = 0
	and OverPaymentAmount = 0
	and WCOffset = 0
	and SSDIOffset = 0
	and StateOffset = 0
	and ThirdParty = 0
	and MotorVehicle = 0
	and AllOtherOffset = 0
	and MedicareTax = 0
	and EmployeeSSTax = 0
	and FedWithhold = 0
	and StateWithhold = 0
	and Premed = 0
	and Hlth = 0
	and Payded = 0
	and Prefsh = 0
	and Prefsd = 0
	and GSelif = 0
	and Premc = 0
	and Lp401k = 0
	and AllOtherDed = 0
	and PreTaxDed = 0
	and PostTaxDed = 0
	and CheckAmount = 0)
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
	count(*)
from #WeeklySummaryValuesLessThanOneWeek
group by ClaimID,
	ClaimPaymentID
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
	DatesEndDate		datetime
)

create table #MultiplePaymentPossibilities
(
	ClaimID			int,
	ClaimPaymentID	int,
	LessThanOneWeekIdentityID	int,
	DatesBeginDate	datetime,
	DatesEndDate	datetime
)

create table #MultiplePaymentPossibilitiesPartialVsWholeWeeks
(
	ClaimID			int,
	ClaimPaymentID	int,
	OriginalFullIdentityID	int,
	OriginalPartialIdentityID	int,
	DatesBeginDate	datetime,
	DatesEndDate	datetime
)

insert into #MultiplePaymentPossibilities
select #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID,
	minBeginDate.IdentityID,
	#Dates.BeginDate,
	#Dates.EndDate
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek minBeginDate
		on minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek maxBeginDate
		on maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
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
	#Dates.EndDate
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek minBeginDate
		on minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek maxBeginDate
		on maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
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
	#Dates.EndDate as DatesEndDate
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek minBeginDate
		on minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and exists (select *
						from #MultiplePaymentPossibilities
						where minBeginDate.IdentityID = #MultiplePaymentPossibilities.LessThanOneWeekIdentityID
							and #MultiplePaymentPossibilities.ClaimID = minBeginDate.ClaimID
							and #MultiplePaymentPossibilities.ClaimPaymentID = minBeginDate.ClaimPaymentID)
			and minBeginDate.PaymentBeginDate = (select min(PaymentBeginDate)
												From #WeeklySummaryValuesLessThanOneWeek
												where minBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
													and minBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
													and exists (select *
																from #MultiplePaymentPossibilities
																where #MultiplePaymentPossibilities.LessThanOneWeekIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
																	and #MultiplePaymentPossibilities.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
																	and #MultiplePaymentPossibilities.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID))
	inner join #WeeklySummaryValuesLessThanOneWeek maxBeginDate
		on maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID
			and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID
			and exists (select *
						from #MultiplePaymentPossibilities
						where maxBeginDate.IdentityID = #MultiplePaymentPossibilities.LessThanOneWeekIdentityID
							and #MultiplePaymentPossibilities.ClaimID = minBeginDate.ClaimID
							and #MultiplePaymentPossibilities.ClaimPaymentID = minBeginDate.ClaimPaymentID)
			and maxBeginDate.PaymentBeginDate = (select max(PaymentBeginDate)
												From #WeeklySummaryValuesLessThanOneWeek
												where maxBeginDate.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
													and maxBeginDate.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
													and exists (select *
																from #MultiplePaymentPossibilities
																where #MultiplePaymentPossibilities.LessThanOneWeekIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
																	and #MultiplePaymentPossibilities.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
																	and #MultiplePaymentPossibilities.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID))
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
	#WeeklySummaryValuesLessThanOneWeek.GrossPaymentAmount,
	#WeeklySummaryValuesLessThanOneWeek.OverPaymentAmount,
	#WeeklySummaryValuesLessThanOneWeek.WCOffset,
	#WeeklySummaryValuesLessThanOneWeek.SSDIOffset ,
	#WeeklySummaryValuesLessThanOneWeek.StateOffset ,
	#WeeklySummaryValuesLessThanOneWeek.ThirdParty ,
	#WeeklySummaryValuesLessThanOneWeek.MotorVehicle ,
	#WeeklySummaryValuesLessThanOneWeek.AllOtherOffset ,
	#WeeklySummaryValuesLessThanOneWeek.MedicareTax ,
	#WeeklySummaryValuesLessThanOneWeek.EmployeeSSTax ,
	#WeeklySummaryValuesLessThanOneWeek.FedWithhold ,
	#WeeklySummaryValuesLessThanOneWeek.StateWithhold ,
	#WeeklySummaryValuesLessThanOneWeek.Premed ,
	#WeeklySummaryValuesLessThanOneWeek.Hlth ,
	#WeeklySummaryValuesLessThanOneWeek.Payded ,
	#WeeklySummaryValuesLessThanOneWeek.Prefsh ,
	#WeeklySummaryValuesLessThanOneWeek.Prefsd ,
	#WeeklySummaryValuesLessThanOneWeek.GSelif ,
	#WeeklySummaryValuesLessThanOneWeek.Premc ,
	#WeeklySummaryValuesLessThanOneWeek.Lp401k ,
	#WeeklySummaryValuesLessThanOneWeek.AllOtherDed ,
	#WeeklySummaryValuesLessThanOneWeek.PreTaxDed,
	#WeeklySummaryValuesLessThanOneWeek.PostTaxDed,
	#WeeklySummaryValuesLessThanOneWeek.CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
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
	#WeeklySummaryValuesLessThanOneWeek.NonPayableDays as NonPayableDays
from #MultiplePaymentsInWeekDetail
	inner join #WeeklySummaryValuesLessThanOneWeek
		on #MultiplePaymentsInWeekDetail.MinIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
			or #MultiplePaymentsInWeekDetail.MaxIdentityID = #WeeklySummaryValuesLessThanOneWeek.IdentityID
where exists (select *
				from #MultiplePaymentsInWeekDetail mp
				where #MultiplePaymentsInWeekDetail.ClaimID = mp.ClaimID
					and #MultiplePaymentsInWeekDetail.ClaimPaymentID = mp.ClaimPaymentID
					and #MultiplePaymentsInWeekDetail.IdentityID = mp.IdentityID
					and mp.IdentityID = (select min(mp2.IdentityID)
										from #MultiplePaymentsInWeekDetail mp2
										where mp.ClaimID = mp2.ClaimID
											and mp.ClaimPaymentID = mp2.ClaimPaymentID))


insert into #MultiplePaymentPossibilitiesPartialVsWholeWeeks
select #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID,
	#WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID,
	weeklySummaryValues.IdentityID,
	#WeeklySummaryValuesLessThanOneWeek.OriginalIdentityID,
	weeklySummaryValues.PaymentBeginDate,
	weeklySummaryValues.PaymentEndDate
from #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID
	inner join #WeeklySummaryValuesLessThanOneWeek
		on #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
			and #WeeklySummaryValuesLessThanOneWeekWithMoreThan1PerPaymentID.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
	inner join #WeeklySummaryValues weeklySummaryValues
		on weeklySummaryValues.ClaimID = #WeeklySummaryValuesLessThanOneWeek.ClaimID
			and weeklySummaryValues.ClaimPaymentID = #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID
			and #WeeklySummaryValuesLessThanOneWeek.PaymentBeginDate >= weeklySummaryValues.PaymentBeginDate
				and #WeeklySummaryValuesLessThanOneWeek.PaymentEndDate <= weeklySummaryValues.PaymentEndDate
				and #WeeklySummaryValuesLessThanOneWeek.WeeklySummaryID != weeklySummaryValues.WeeklySummaryID
where 
not exists (select *
				from #InsertWeeklySummaryValuesRecords
				where #WeeklySummaryValuesLessThanOneWeek.ClaimID = #InsertWeeklySummaryValuesRecords.ClaimID
					and #WeeklySummaryValuesLessThanOneWeek.ClaimPaymentID = #InsertWeeklySummaryValuesRecords.ClaimPaymentID
					and weeklySummaryValues.PaymentBeginDate = #InsertWeeklySummaryValuesRecords.PaymentBeginDate
					and weeklySummaryValues.PaymentEndDate = #InsertWeeklySummaryValuesRecords.PaymentEndDate)



insert into #WeeklySummaryValues
select partialIdentity.WeeklySummaryID,
	partialIdentity.ClaimID,
	partialIdentity.ClaimPaymentID,
	fullIdentity.PaymentBeginDate,
	fullIdentity.PaymentEndDate,
	partialIdentity.GrossPaymentAmount,
	partialIdentity.OverPaymentAmount,
	partialIdentity.WCOffset,
	partialIdentity.SSDIOffset ,
	partialIdentity.StateOffset ,
	partialIdentity.ThirdParty ,
	partialIdentity.MotorVehicle ,
	partialIdentity.AllOtherOffset ,
	partialIdentity.MedicareTax ,
	partialIdentity.EmployeeSSTax ,
	partialIdentity.FedWithhold ,
	partialIdentity.StateWithhold ,
	partialIdentity.Premed ,
	partialIdentity.Hlth ,
	partialIdentity.Payded ,
	partialIdentity.Prefsh ,
	partialIdentity.Prefsd ,
	partialIdentity.GSelif ,
	partialIdentity.Premc ,
	partialIdentity.Lp401k ,
	partialIdentity.AllOtherDed ,
	partialIdentity.PreTaxDed,
	partialIdentity.PostTaxDed,
	partialIdentity.CheckAmount,
	partialIdentity.BatchCycleDate,
	partialIdentity.ClaimPaymentStatusCode,
	partialIdentity.NonPayablePeriodBeginDate,
	partialIdentity.NonPayablePeriodEndDate,
	partialIdentity.TotalDays,
	partialIdentity.DaysInIndexWeek,
	partialIdentity.NonPayableDays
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
		

update #InsertWeeklySummaryValuesRecords
set NonPayablePeriodBeginDate = #WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = #WeeklySummaryValuesLessThanOneWeek.NonPayablePeriodEndDate
from #InsertWeeklySummaryValuesRecords
	inner join #MultiplePaymentsInWeekDetail
		on #InsertWeeklySummaryValuesRecords.ClaimID = #MultiplePaymentsInWeekDetail.ClaimID
			and #InsertWeeklySummaryValuesRecords.ClaimPaymentID = #MultiplePaymentsInWeekDetail.ClaimPaymentID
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
	GrossPaymentAmount,
	OverPaymentAmount,
	WCOffset,
	SSDIOffset ,
	StateOffset ,
	ThirdParty ,
	MotorVehicle ,
	AllOtherOffset ,
	MedicareTax ,
	EmployeeSSTax ,
	FedWithhold ,
	StateWithhold ,
	Premed ,
	Hlth ,
	Payded ,
	Prefsh ,
	Prefsd ,
	GSelif ,
	Premc ,
	Lp401k ,
	AllOtherDed ,
	PreTaxDed,
	PostTaxDed,
	CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	TotalDays,
	DaysInIndexWeek,
	NonPayableDays
from #InsertWeeklySummaryValuesRecords				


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
			and valuesNonPayableEmpty.PaymentBeginDate <= valuesNonPayablePopulated.PaymentBeginDate
			and valuesNonPayableEmpty.PaymentEndDate >= valuesNonPayablePopulated.PaymentEndDate
			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
			and datediff(dd,valuesNonPayablePopulated.NonPayablePeriodBeginDate,valuesNonPayablePopulated.NonPayablePeriodEndDate) < 7
where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null
		
--update #WeeklySummaryValues
--set NonPayableDays = datediff(dd,case
--									when NonPayablePeriodEndDate <= PaymentEndDate
--										then NonPayablePeriodEndDate
--									else
--										PaymentEndDate
--								end,
--								case
--								when NonPayablePeriodBeginDate >= PaymentBeginDate
--									then NonPayablePeriodBeginDate
--								else
--									PaymentBeginDate
--								end
--								) - 1

--where NonPayablePeriodBeginDate is not null
--and NonPayablePeriodEndDate is not null


update #WeeklySummaryValues
set NonPayableDays =  -1 * (
	
	(DATEDIFF(dd, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) + 1) 
	-(DATEDIFF(wk, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) * 2) 
	-(CASE WHEN DATENAME(dw, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end) = 'Sunday' THEN 1 ELSE 0 END) 
	-(CASE WHEN DATENAME(dw, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) = 'Saturday' THEN 1 ELSE 0 END))
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null



update #WeeklySummaryValues
set DaysInIndexWeek = (DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1) - 
							(DATEDIFF(wk, PaymentBeginDate, PaymentEndDate) * 2) -
							(CASE 
								WHEN DATENAME(dw, PaymentBeginDate) = 'Sunday' 
									THEN 1 ELSE 0 
							END) -
							(CASE 
								WHEN DATENAME(dw, PaymentEndDate) = 'Saturday' 
									THEN 1 ELSE 0 
							END)


update #WeeklySummaryValues
set DaysInIndexWeek = DaysInIndexWeek + NonPayableDays



create table #TotalDaysByWeeklySummaryID
(
	ClaimID			int,
	ClaimPaymentID	int,
	WeeklySummaryID	int,
	TotalDays		int
)

insert into #TotalDaysByWeeklySummaryID
select ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	sum(DaysInIndexWeek) as TotalDays
from #WeeklySummaryValues
group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID

update #WeeklySummaryValues
set TotalDays = #TotalDaysByWeeklySummaryID.TotalDays
from #TotalDaysByWeeklySummaryID
where #WeeklySummaryValues.ClaimID = #TotalDaysByWeeklySummaryID.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #TotalDaysByWeeklySummaryID.ClaimPaymentID
and #WeeklySummaryValues.WeeklySummaryID = #TotalDaysByWeeklySummaryID.WeeklySummaryID



create table #DuplicateRecordsWithZeroAmounts
(
	ClaimID			int,
	ClaimPaymentID	int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime
)

insert into #DuplicateRecordsWithZeroAmounts
select valuesNonPayableEmpty.ClaimID ,
	valuesNonPayableEmpty.ClaimPaymentID ,
	valuesNonPayableEmpty.PaymentBeginDate ,
	valuesNonPayableEmpty.PaymentEndDate
from #WeeklySummaryValues valuesNonPayableEmpty
	inner join #WeeklySummaryValues valuesNonPayablePopulated
		on valuesNonPayableEmpty.ClaimID = valuesNonPayablePopulated.ClaimID
			and valuesNonPayableEmpty.ClaimPaymentID = valuesNonPayablePopulated.ClaimPaymentID
			and valuesNonPayableEmpty.PaymentBeginDate = valuesNonPayablePopulated.PaymentBeginDate
			and valuesNonPayableEmpty.PaymentEndDate = valuesNonPayablePopulated.PaymentEndDate
			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null
	and ((valuesNonPayableEmpty.GrossPaymentAmount = 0
		and valuesNonPayableEmpty.OverPaymentAmount = 0
		and valuesNonPayableEmpty.WCOffset = 0
		and valuesNonPayableEmpty.SSDIOffset = 0
		and valuesNonPayableEmpty.StateOffset = 0
		and valuesNonPayableEmpty.ThirdParty = 0
		and valuesNonPayableEmpty.MotorVehicle = 0
		and valuesNonPayableEmpty.AllOtherOffset = 0
		and valuesNonPayableEmpty.MedicareTax = 0
		and valuesNonPayableEmpty.EmployeeSSTax = 0
		and valuesNonPayableEmpty.FedWithhold = 0
		and valuesNonPayableEmpty.StateWithhold = 0
		and valuesNonPayableEmpty.Premed = 0
		and valuesNonPayableEmpty.Hlth = 0
		and valuesNonPayableEmpty.Payded = 0
		and valuesNonPayableEmpty.Prefsh = 0
		and valuesNonPayableEmpty.Prefsd = 0
		and valuesNonPayableEmpty.GSelif = 0
		and valuesNonPayableEmpty.Premc = 0
		and valuesNonPayableEmpty.Lp401k = 0
		and valuesNonPayableEmpty.AllOtherDed = 0
		and valuesNonPayableEmpty.PreTaxDed = 0
		and valuesNonPayableEmpty.PostTaxDed = 0
		and valuesNonPayableEmpty.CheckAmount = 0
		)
		or valuesNonPayableEmpty.DaysInIndexWeek = 0
	)


	
update #WeeklySummaryValues
set GrossPaymentAmount = GrossPaymentAmount * DaysInIndexWeek / TotalDays
	,OverPaymentAmount = OverPaymentAmount * DaysInIndexWeek / TotalDays
	,WCOffset = WCOffset * DaysInIndexWeek / TotalDays
	,SSDIOffset = SSDIOffset * DaysInIndexWeek / TotalDays
	,StateOffset = StateOffset * DaysInIndexWeek / TotalDays
	,ThirdParty = ThirdParty * DaysInIndexWeek / TotalDays
	,MotorVehicle = MotorVehicle * DaysInIndexWeek / TotalDays
	,AllOtherOffset = AllOtherOffset * DaysInIndexWeek / TotalDays
	,MedicareTax = MedicareTax * DaysInIndexWeek / TotalDays
	,EmployeeSSTax = EmployeeSSTax * DaysInIndexWeek / TotalDays
	,FedWithhold = FedWithhold * DaysInIndexWeek / TotalDays
	,StateWithhold = StateWithhold * DaysInIndexWeek / TotalDays
	,Premed = Premed * DaysInIndexWeek / TotalDays
	,Hlth = Hlth * DaysInIndexWeek / TotalDays
	,Payded = Payded * DaysInIndexWeek / TotalDays
	,Prefsh = Prefsh * DaysInIndexWeek / TotalDays
	,Prefsd = Prefsd * DaysInIndexWeek / TotalDays
	,GSelif = GSelif * DaysInIndexWeek / TotalDays
	,Premc = Premc * DaysInIndexWeek / TotalDays
	,Lp401k = Lp401k * DaysInIndexWeek / TotalDays
	,AllOtherDed = AllOtherDed * DaysInIndexWeek / TotalDays
	,PreTaxDed = PreTaxDed * DaysInIndexWeek / TotalDays
	,PostTaxDed = PostTaxDed * DaysInIndexWeek / TotalDays
	,CheckAmount = CheckAmount * DaysInIndexWeek / TotalDays
where TotalDays != 0


insert into #WeeklySummaryValueTotals
select ClaimID,
	ClaimPaymentID,
	sum(GrossPaymentAmount) as GrossPaymentAmount,
	sum(OverPaymentAmount) as OverPaymentAmount,
	sum(WCOffset) as WCOffset,
	sum(SSDIOffset) as SSDIOffset,
	sum(StateOffset) as StateOffset,
	sum(ThirdParty) as ThirdParty,
	sum(MotorVehicle) as MotorVehicle,
	sum(AllOtherOffset) as AllOtherOffset,
	sum(MedicareTax) as MedicareTax,
	sum(EmployeeSSTax) as EmployeeSSTax,
	sum(FedWithhold) as FedWithhold,
	sum(StateWithhold) as StateWithhold,
	sum(Premed) as Premed,
	sum(Hlth) as Hlth,
	sum(Payded) as Payded,
	sum(Prefsh) as Prefsh,
	sum(Prefsd) as Prefsd,
	sum(GSelif) as GSelif,
	sum(Premc) as Premc,
	sum(Lp401k) as Lp401k,
	sum(AllOtherDed) as AllOtherDed,
	sum(PreTaxDed) as PreTaxDed,
	sum(PostTaxDed) as PostTaxDed,
	sum(CheckAmount) as CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode
from #WeeklySummaryValues
group by ClaimID,
	ClaimPaymentID,
	BatchCycleDate,
	ClaimPaymentStatusCode

insert into #WeeklySummaryTotalsByClaimIDAndClaimPaymentID
select ClaimID,
	ClaimPaymentID,
	sum(GrossPaymentAmount) as GrossPaymentAmount,
	sum(OverPaymentAmount) as OverPaymentAmount,
	sum(WCOffset) as WCOffset,
	sum(SSDIOffset) as SSDIOffset,
	sum(StateOffset) as StateOffset,
	sum(ThirdParty) as ThirdParty,
	sum(MotorVehicle) as MotorVehicle,
	sum(AllOtherOffset) as AllOtherOffset,
	sum(MedicareTax) as MedicareTax,
	sum(EmployeeSSTax) as EmployeeSSTax,
	sum(FedWithhold) as FedWithhold,
	sum(StateWithhold) as StateWithhold,
	sum(Premed) as Premed,
	sum(Hlth) as Hlth,
	sum(Payded) as Payded,
	sum(Prefsh) as Prefsh,
	sum(Prefsd) as Prefsd,
	sum(GSelif) as GSelif,
	sum(Premc) as Premc,
	sum(Lp401k) as Lp401k,
	sum(AllOtherDed) as AllOtherDed,
	sum(PreTaxDed) as PreTaxDed,
	sum(PostTaxDed) as PostTaxDed,
	sum(CheckAmount) as CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode

from #WeeklyAmountsSummary
group by ClaimID,
	ClaimPaymentID,
	BatchCycleDate,
	ClaimPaymentStatusCode



insert into #WeeklySummaryValueDifferences
select s.ClaimID,
	s.ClaimPaymentID,
	s.GrossPaymentAmount,
	t.GrossPaymentAmount,
	s.OverPaymentAmount,
	t.OverPaymentAmount,
	s.WCOffset,
	t.WCOffset,
	s.SSDIOffset,
	t.SSDIOffset,
	s.StateOffset,
	t.StateOffset,
	s.ThirdParty,
	t.ThirdParty,
	s.MotorVehicle,
	t.MotorVehicle,
	s.AllOtherOffset,
	t.AllOtherOffset,
	s.MedicareTax,
	t.MedicareTax,
	s.EmployeeSSTax,
	t.EmployeeSSTax,
	s.FedWithhold,
	t.FedWithhold,
	s.StateWithhold,
	t.StateWithhold,
	s.Premed,
	t.Premed,
	s.Hlth,
	t.Hlth,
	s.Payded,
	t.Payded,
	s.Prefsh,
	t.Prefsh,
	s.Prefsd,
	t.Prefsd,
	s.GSelif,
	t.GSelif,
	s.Premc,
	t.Premc,
	s.Lp401k,
	t.Lp401k,
	s.AllOtherDed,
	t.AllOtherDed,
	s.PreTaxDed,
	t.PreTaxDed,
	s.PostTaxDed,
	t.PostTaxDed,
	s.CheckAmount,
	t.CheckAmount,
	s.BatchCycleDate,
	s.ClaimPaymentStatusCode
from #WeeklySummaryTotalsByClaimIDAndClaimPaymentID s
	inner join #WeeklySummaryValueTotals t
		on s.ClaimID = t.ClaimID
			and s.ClaimPaymentID = t.ClaimPaymentID
			and s.BatchCycleDate = t.BatchCycleDate
			and s.ClaimPaymentStatusCode = t.ClaimPaymentStatusCode
where (s.GrossPaymentAmount != t.GrossPaymentAmount
		or s.OverPaymentAmount != t.OverPaymentAmount
		or s.WCOffset != t.WCOffset
		or s.SSDIOffset != t.SSDIOffset
		or s.StateOffset != t.StateOffset
		or s.ThirdParty != t.ThirdParty
		or s.MotorVehicle != t.MotorVehicle
		or s.AllOtherOffset != t.AllOtherOffset
		or s.MedicareTax != t.MedicareTax
		or s.EmployeeSSTax != t.EmployeeSSTax
		or s.FedWithhold != t.FedWithhold
		or s.StateWithhold != t.StateWithhold
		or s.Premed != t.Premed
		or s.Hlth != t.Hlth
		or s.Payded != t.Payded
		or s.Prefsh != t.Prefsh
		or s.Prefsd != t.Prefsd
		or s.GSelif != t.GSelif
		or s.Premc != t.Premc
		or s.Lp401k != t.Lp401k
		or s.AllOtherDed != t.AllOtherDed
		or s.PreTaxDed != t.PreTaxDed
		or s.PostTaxDed != t.PostTaxDed
		or s.CheckAmount != t.CheckAmount)


update #WeeklySummaryValues
set GrossPaymentAmount = #WeeklySummaryValues.GrossPaymentAmount 
	+ (#WeeklySummaryValueDifferences.GrossPaymentAmountOriginal - #WeeklySummaryValueDifferences.GrossPaymentAmount)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.GrossPaymentAmount != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.GrossPaymentAmount != 0
										)

update #WeeklySummaryValues
set OverPaymentAmount = #WeeklySummaryValues.OverPaymentAmount 
	+ (#WeeklySummaryValueDifferences.OverPaymentAmountOriginal - #WeeklySummaryValueDifferences.OverPaymentAmount)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.OverPaymentAmount != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.OverPaymentAmount != 0
										)


update #WeeklySummaryValues
set WCOffset = #WeeklySummaryValues.WCOffset 
	+ (#WeeklySummaryValueDifferences.WCOffsetOriginal - #WeeklySummaryValueDifferences.WCOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.WCOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.WCOffset != 0
										)

update #WeeklySummaryValues
set SSDIOffset = #WeeklySummaryValues.SSDIOffset 
	+ (#WeeklySummaryValueDifferences.SSDIOffsetOriginal - #WeeklySummaryValueDifferences.SSDIOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.SSDIOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.SSDIOffset != 0
										)

update #WeeklySummaryValues
set StateOffset = #WeeklySummaryValues.StateOffset 
	+ (#WeeklySummaryValueDifferences.StateOffsetOriginal - #WeeklySummaryValueDifferences.StateOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.StateOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.StateOffset != 0
										)

update #WeeklySummaryValues
set ThirdParty = #WeeklySummaryValues.ThirdParty 
	+ (#WeeklySummaryValueDifferences.ThirdPartyOriginal - #WeeklySummaryValueDifferences.ThirdParty)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.ThirdParty != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.ThirdParty != 0
										)

update #WeeklySummaryValues
set MotorVehicle = #WeeklySummaryValues.MotorVehicle 
	+ (#WeeklySummaryValueDifferences.MotorVehicleOriginal - #WeeklySummaryValueDifferences.MotorVehicle)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.MotorVehicle != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.MotorVehicle != 0
										)

update #WeeklySummaryValues
set AllOtherOffset = #WeeklySummaryValues.AllOtherOffset 
	+ (#WeeklySummaryValueDifferences.AllOtherOffsetOriginal - #WeeklySummaryValueDifferences.AllOtherOffset)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.AllOtherOffset != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.AllOtherOffset != 0
										)


update #WeeklySummaryValues
set MedicareTax = #WeeklySummaryValues.MedicareTax 
	+ (#WeeklySummaryValueDifferences.MedicareTaxOriginal - #WeeklySummaryValueDifferences.MedicareTax)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.MedicareTax != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.MedicareTax != 0
										)


update #WeeklySummaryValues
set EmployeeSSTax = #WeeklySummaryValues.EmployeeSSTax 
	+ (#WeeklySummaryValueDifferences.EmployeeSSTaxOriginal - #WeeklySummaryValueDifferences.EmployeeSSTax)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.EmployeeSSTax != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.EmployeeSSTax != 0
										)

update #WeeklySummaryValues
set FedWithhold = #WeeklySummaryValues.FedWithhold 
	+ (#WeeklySummaryValueDifferences.FedWithholdOriginal - #WeeklySummaryValueDifferences.FedWithhold)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.FedWithhold != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.FedWithhold != 0
										)

update #WeeklySummaryValues
set StateWithhold = #WeeklySummaryValues.StateWithhold 
	+ (#WeeklySummaryValueDifferences.StateWithholdOriginal - #WeeklySummaryValueDifferences.StateWithhold)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.StateWithhold != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.StateWithhold != 0
										)


update #WeeklySummaryValues
set Premed = #WeeklySummaryValues.Premed 
	+ (#WeeklySummaryValueDifferences.PremedOriginal - #WeeklySummaryValueDifferences.Premed)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Premed != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Premed != 0
										)


update #WeeklySummaryValues
set Hlth = #WeeklySummaryValues.Hlth 
	+ (#WeeklySummaryValueDifferences.HlthOriginal - #WeeklySummaryValueDifferences.Hlth)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Hlth != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Hlth != 0
										)

update #WeeklySummaryValues
set Payded = #WeeklySummaryValues.Payded 
	+ (#WeeklySummaryValueDifferences.PaydedOriginal - #WeeklySummaryValueDifferences.Payded)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Payded != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Payded != 0
										)


update #WeeklySummaryValues
set Prefsh = #WeeklySummaryValues.Prefsh 
	+ (#WeeklySummaryValueDifferences.PrefshOriginal - #WeeklySummaryValueDifferences.Prefsh)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Prefsh != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Prefsh != 0
										)

update #WeeklySummaryValues
set Prefsd = #WeeklySummaryValues.Prefsd 
	+ (#WeeklySummaryValueDifferences.PrefsdOriginal - #WeeklySummaryValueDifferences.Prefsd)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Prefsd != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Prefsd != 0
										)

update #WeeklySummaryValues
set GSelif = #WeeklySummaryValues.GSelif 
	+ (#WeeklySummaryValueDifferences.GSelifOriginal - #WeeklySummaryValueDifferences.GSelif)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.GSelif != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.GSelif != 0
										)

update #WeeklySummaryValues
set Premc = #WeeklySummaryValues.Premc 
	+ (#WeeklySummaryValueDifferences.PremcOriginal - #WeeklySummaryValueDifferences.Premc)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Premc != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Premc != 0
										)

update #WeeklySummaryValues
set Lp401k = #WeeklySummaryValues.Lp401k 
	+ (#WeeklySummaryValueDifferences.Lp401kOriginal - #WeeklySummaryValueDifferences.Lp401k)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.Lp401k != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.Lp401k != 0
										)

update #WeeklySummaryValues
set AllOtherDed = #WeeklySummaryValues.AllOtherDed 
	+ (#WeeklySummaryValueDifferences.AllOtherDedOriginal - #WeeklySummaryValueDifferences.AllOtherDed)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.AllOtherDed != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.AllOtherDed != 0
										)

update #WeeklySummaryValues
set PreTaxDed = #WeeklySummaryValues.PreTaxDed 
	+ (#WeeklySummaryValueDifferences.PreTaxDedOriginal - #WeeklySummaryValueDifferences.PreTaxDed)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.PreTaxDed != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.PreTaxDed != 0
										)

update #WeeklySummaryValues
set PostTaxDed = #WeeklySummaryValues.PostTaxDed 
	+ (#WeeklySummaryValueDifferences.PostTaxDedOriginal - #WeeklySummaryValueDifferences.PostTaxDed)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.PostTaxDed != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.PostTaxDed != 0
										)

update #WeeklySummaryValues
set CheckAmount = #WeeklySummaryValues.CheckAmount 
	+ (#WeeklySummaryValueDifferences.CheckAmountOriginal - #WeeklySummaryValueDifferences.CheckAmount)
from #WeeklySummaryValueDifferences
where #WeeklySummaryValues.ClaimID = #WeeklySummaryValueDifferences.ClaimID
and #WeeklySummaryValues.ClaimPaymentID = #WeeklySummaryValueDifferences.ClaimPaymentID
and #WeeklySummaryValues.BatchCycleDate = #WeeklySummaryValueDifferences.BatchCycleDate
and #WeeklySummaryValues.ClaimPaymentStatusCode = #WeeklySummaryValueDifferences.ClaimPaymentStatusCode
and #WeeklySummaryValues.CheckAmount != 0
and #WeeklySummaryValues.IdentityID = (select min(sumValues2.IdentityID)
										from #WeeklySummaryValues sumValues2
										where #WeeklySummaryValues.ClaimID = sumValues2.ClaimID
											and #WeeklySummaryValues.ClaimPaymentID = sumValues2.ClaimPaymentID
											and #WeeklySummaryValues.BatchCycleDate = sumValues2.BatchCycleDate
											and #WeeklySummaryValues.ClaimPaymentStatusCode = sumValues2.ClaimPaymentStatusCode
											and sumValues2.CheckAmount != 0
										)



insert into #WeeklySummaryValuesSummaryTotals
select ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	sum(GrossPaymentAmount) as GrossPaymentAmount,
	sum(OverPaymentAmount) as OverPaymentAmount,
	sum(WCOffset) as WCOffset,
	sum(SSDIOffset) as SSDIOffset,
	sum(StateOffset) as StateOffset,
	sum(ThirdParty) as ThirdParty,
	sum(MotorVehicle) as MotorVehicle,
	sum(AllOtherOffset) as AllOtherOffset,
	sum(MedicareTax) as MedicareTax,
	sum(EmployeeSSTax) as EmployeeSSTax,
	sum(FedWithhold) as FedWithhold,
	sum(StateWithhold) as StateWithhold,
	sum(Premed) as Premed,
	sum(Hlth) as Hlth,
	sum(Payded) as Payded,
	sum(Prefsh) as Prefsh,
	sum(Prefsd) as Prefsd,
	sum(GSelif) as GSelif,
	sum(Premc) as Premc,
	sum(Lp401k) as Lp401k,
	sum(AllOtherDed) as AllOtherDed,
	sum(PreTaxDed) as PreTaxDed,
	sum(PostTaxDed) as PostTaxDed,
	sum(CheckAmount) as CheckAmount,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate
from #WeeklySummaryValues
group by ClaimID,
	ClaimPaymentID,
	PaymentBeginDate,
	PaymentEndDate,
	BatchCycleDate,
	ClaimPaymentStatusCode,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate


delete
from #WeeklySummaryValuesSummaryTotals
where GrossPaymentAmount = 0
	and OverPaymentAmount = 0
	and WCOffset = 0
	and SSDIOffset = 0
	and StateOffset = 0
	and ThirdParty = 0
	and MotorVehicle = 0
	and AllOtherOffset = 0
	and MedicareTax = 0
	and EmployeeSSTax = 0
	and FedWithhold = 0
	and StateWithhold = 0
	and Premed = 0
	and Hlth = 0
	and Payded = 0
	and Prefsh = 0
	and Prefsd = 0
	and GSelif = 0
	and Premc = 0
	and Lp401k = 0
	and AllOtherDed = 0
	and PreTaxDed = 0
	and PostTaxDed = 0
	and CheckAmount = 0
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


delete
from #WeeklySummaryValuesSummaryTotals
where isnull(GrossPaymentAmount,0) = 0
	and isnull(OverPaymentAmount,0) = 0
	and isnull(WCOffset,0) = 0
	and isnull(SSDIOffset,0) = 0
	and isnull(StateOffset,0) = 0
	and isnull(ThirdParty,0) = 0
	and isnull(MotorVehicle,0) = 0
	and isnull(AllOtherOffset,0) = 0
	and isnull(MedicareTax,0) = 0
	and isnull(EmployeeSSTax,0) = 0
	and isnull(FedWithhold,0) = 0
	and isnull(StateWithhold,0) = 0
	and isnull(Premed,0) = 0
	and isnull(Hlth,0) = 0
	and isnull(Payded,0) = 0
	and isnull(Prefsh,0) = 0
	and isnull(Prefsd,0) = 0
	and isnull(GSelif,0) = 0
	and isnull(Premc,0) = 0
	and isnull(Lp401k,0) = 0
	and isnull(AllOtherDed,0) = 0
	and isnull(PreTaxDed,0) = 0
	and isnull(PostTaxDed,0) = 0
	and isnull(CheckAmount,0) = 0




alter table #WeeklySummaryValuesSummaryTotals
add NetCheckBenefit decimal(15,2)

update #WeeklySummaryValuesSummaryTotals
set NetCheckBenefit = GrossPaymentAmount + OverPaymentAmount + WCOffset + SSDIOffset + StateOffset + ThirdParty
	+ MotorVehicle + AllOtherOffset + MedicareTax + EmployeeSSTax + FedWithhold + StateWithhold + PreTaxDed
	--+ Premed + Hlth + Payded 
	--+ Prefsh + Prefsd + GSelif + Premc + Lp401k + AllOtherDed


  
insert into #WeeklySummaryValueStrings
select ClaimID,
	ClaimPaymentID
	,REPLACE(CONVERT(varchar(10), PaymentBeginDate, 110),'-','') as PaymentBeginDate
	,REPLACE(CONVERT(varchar(10), PaymentEndDate, 110),'-','') as PaymentEndDate
	,ltrim(rtrim(str(GrossPaymentAmount,11,2)))
	,ltrim(rtrim(str(case when OverpaymentAmount != 0 then OverpaymentAmount else null end,11,2)))
	,ltrim(rtrim(str(case when WCOffset != 0 then WCOffset else null end,11,2)))
	,ltrim(rtrim(str(case when SSDIOffset != 0 then SSDIOffset else null end,11,2)))
	,ltrim(rtrim(str(case when StateOffset != 0 then StateOffset else null end,11,2)))
	,ltrim(rtrim(str(case when ThirdParty != 0 then ThirdParty else null end,11,2)))
	,ltrim(rtrim(str(case when MotorVehicle != 0 then MotorVehicle else null end,11,2)))
	,ltrim(rtrim(str(case when AllOtherOffset != 0 then AllOtherOffset else null end,11,2)))
	,ltrim(rtrim(str(case when MedicareTax != 0 then MedicareTax else null end,11,2)))
	,ltrim(rtrim(str(case when EmployeeSSTax != 0 then EmployeeSSTax else null end,11,2)))
	,ltrim(rtrim(str(case when FedWithhold != 0 then FedWithhold else null end,11,2)))
	,ltrim(rtrim(str(case when StateWithhold != 0 then StateWithhold else null end,11,2)))
	,ltrim(rtrim(str(case when Premed != 0 then Premed else null end,11,2)))
	,ltrim(rtrim(str(case when Hlth != 0 then Hlth else null end,11,2)))
	,ltrim(rtrim(str(case when Payded != 0 then Payded else null end,11,2)))
	,ltrim(rtrim(str(case when Prefsh != 0 then Prefsh else null end,11,2)))
	,ltrim(rtrim(str(case when Prefsd != 0 then Prefsd else null end,11,2)))
	,ltrim(rtrim(str(case when GSelif != 0 then GSelif else null end,11,2)))
	,ltrim(rtrim(str(case when Premc != 0 then Premc else null end,11,2)))
	,ltrim(rtrim(str(case when Lp401k != 0 then Lp401k else null end,11,2)))
	,ltrim(rtrim(str(case when AllOtherDed != 0 then AllOtherDed else null end,11,2)))
	,ltrim(rtrim(str(case when PreTaxDed != 0 then PreTaxDed else null end,11,2)))
	,ltrim(rtrim(str(case when PostTaxDed != 0 then PostTaxDed else null end,11,2)))
	,ltrim(rtrim(str(case when CheckAmount != 0 then CheckAmount else null end,11,2)))
	,ltrim(rtrim(str(NetCheckBenefit,11,2)))
	,BatchCycleDate
	,ClaimPaymentStatusCode
	,REPLACE(CONVERT(varchar(10), NonPayablePeriodBeginDate, 110),'-','') as NonPayablePeriodBeginDate
	,REPLACE(CONVERT(varchar(10), NonPayablePeriodEndDate, 110),'-','') as NonPayablePeriodEndDate
from #WeeklySummaryValuesSummaryTotals
where not exists (select *
				from #DuplicateRecordsWithZeroAmounts
				where #WeeklySummaryValuesSummaryTotals.ClaimID = #DuplicateRecordsWithZeroAmounts.ClaimID
					and #WeeklySummaryValuesSummaryTotals.ClaimPaymentID = #DuplicateRecordsWithZeroAmounts.ClaimPaymentID
					and #WeeklySummaryValuesSummaryTotals.PaymentBeginDate = #DuplicateRecordsWithZeroAmounts.PaymentBeginDate
					and #WeeklySummaryValuesSummaryTotals.PaymentEndDate = #DuplicateRecordsWithZeroAmounts.PaymentEndDate
					and #WeeklySummaryValuesSummaryTotals.NonPayablePeriodBeginDate is null
					and #WeeklySummaryValuesSummaryTotals.NonPayablePeriodEndDate is null)

                      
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
 Field26,
 Field27,
 Field28,
 Field29,
 Field30,
 Field31,
 Field32,
 Field33,
 Field34,
 Field35,
 Field36,
 Field37,
 Field38,
 Field39,
 Field40,
 Field41,
 Field42,
 Field43,
 Field44,
 Field45,
 Field46,
 Field47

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
		then R8.employeeidentifier
	else
		ltrim(rtrim(CLI.EmployeeID))
 end +'-'
	+ #WeeklySummaryValueStrings.ClaimPaymentStatusCode + '-'
	+ #WeeklySummaryValueStrings.PaymentBeginDate 
	+ '-'+#WeeklySummaryValueStrings.PaymentEndDate
	+ '-'+isnull(#WeeklySummaryValueStrings.NonPayablePeriodBeginDate,'')
	+ '-'+isnull(#WeeklySummaryValueStrings.NonPayablePeriodEndDate,''),       -- KeyField3                      
 ltrim(rtrim(MEM.NameLast)),		-- Field1 - Last Name
 ltrim(rtrim(MEM.NameFirst)),		-- Field2 - First Name                  
 MEM.SSN,							-- Field3 - Taxpayer ID
 case
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0
		then R8.employeeidentifier
	else
		ltrim(rtrim(CLI.EmployeeID))
 end,   -- Field4   -- EmployeeID
 CP.ClaimID,	-- Field5 - ClaimID
 REPLACE(CONVERT(varchar(10), CI.DisabilityBeginDate, 110),'-',''),                  -- Field6 -- Date of Disability                     
 case
	when C.AdminAreaCode = 'SIS'
		then 'SISTD'
	else
		C.AdminAreaCode
end, -- Field7 - Coverage
 ltrim(rtrim(IA.PolicyID)), -- Field8 - PolicyNumber
 convert(int,RIGHT(IA.DivisionID,4)),                             -- Field9   -- Division Number                  
 REPLACE(CONVERT(varchar(10), #WeeklySummaryValueStrings.BatchCycleDate, 110),'-',''),                  -- Field10 -- Payment Date                     
 CP.paymenttypecode, -- Field11 - PaymentType
 CP.ClaimPaymentID, -- Field12 - Check/EFT #
 #WeeklySummaryValueStrings.ClaimPaymentStatusCode, -- Field13 - Payment Status
 #WeeklySummaryValueStrings.PaymentBeginDate,                 -- Field14 -- Payment Begin Date
 #WeeklySummaryValueStrings.PaymentEndDate,                 -- Field15  -- Payment end Date                   
	#WeeklySummaryValueStrings.NonPayablePeriodBeginDate , -- Field16
	#WeeklySummaryValueStrings.NonPayablePeriodEndDate,  -- Field17
 null, -- Field18 - Non Pay Start 2
 null, -- Field19 - Non Pay End 2
 null, -- Field20 - Non Pay Start 3
 null, -- Field21 - Non Pay End 3
	#WeeklySummaryValueStrings.GrossPaymentAmount,  -- Field22
	#WeeklySummaryValueStrings.OverPaymentAmount,  -- Field23
	#WeeklySummaryValueStrings.WCOffset,  -- Field24
	#WeeklySummaryValueStrings.SSDIOffset,  -- Field25
	#WeeklySummaryValueStrings.StateOffset,  -- Field26
	#WeeklySummaryValueStrings.ThirdParty,  -- Field27
	#WeeklySummaryValueStrings.MotorVehicle,  -- Field28
	#WeeklySummaryValueStrings.AllOtherOffset,  -- Field29
	#WeeklySummaryValueStrings.MedicareTax,  -- Field30
	#WeeklySummaryValueStrings.EmployeeSSTax,  -- Field31
	#WeeklySummaryValueStrings.FedWithhold,  -- Field32
	#WeeklySummaryValueStrings.StateWithhold,  -- Field33
	#WeeklySummaryValueStrings.Premed,  -- Field34
	#WeeklySummaryValueStrings.HLTH,  -- Field35
	#WeeklySummaryValueStrings.Payded,  -- Field36
	#WeeklySummaryValueStrings.Prefsh,  -- Field37
	#WeeklySummaryValueStrings.Prefsd,  -- Field38
	#WeeklySummaryValueStrings.GSelif,  -- Field39
	#WeeklySummaryValueStrings.Premc,  -- Field40
	#WeeklySummaryValueStrings.Lp401k,  -- Field41
	#WeeklySummaryValueStrings.AllOtherDed,  -- Field42
	#WeeklySummaryValueStrings.PreTaxDed,  -- Field43
	#WeeklySummaryValueStrings.NetCheckBenefit,  -- Field44
	#WeeklySummaryValueStrings.PostTaxDed,  -- Field45
	#WeeklySummaryValueStrings.CheckAmount,  -- Field46
	R8.departmentcode -- Field47




 FROM                 
 DataIOClaimPayment CP   
 inner join DataIOClaim C
	on CP.mapJobID = C.mapJobID
		and CP.ClaimID = C.ClaimID              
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
 INNER JOIN carOCIBASClaimStatusMapping M            
  ON M.BASEventCode = CS.ClaimStatusEventCode            
  AND M.BASTypeCode = CS.ClaimStatusTypeCode            
  AND M.BASReasonCode = CS.ClaimStatusReasonCode            
  inner join #WeeklySummaryValueStrings
	on CP.ClaimPaymentID = #WeeklySummaryValueStrings.ClaimPaymentID      
		and CP.ClaimID = #WeeklySummaryValueStrings.ClaimID 
 LEFT JOIN DataIOTCSDemo ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.EmployeeTaxPayerId  
	AND MEM.mapJobID = ELIG.mapJobID                       
LEFT JOIN #Record8 R8
   ON REPLACE(MEM.SSN,'-','') = R8.taxpayeridentifier 
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      

                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                      

drop table #Record8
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
   SELECT @varSPName = object_name(@@PROCID)
                      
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

GO

EXEC DBA.StageToDBO

GO