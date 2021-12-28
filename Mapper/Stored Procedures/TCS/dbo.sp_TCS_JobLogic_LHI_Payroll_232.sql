Create Procedure stage.sp_TCS_JobLogic_LHI_Payroll_232                    
      (                        
       @intClientID  as int,                        
       @intJobID   as int,                        
       @intSystemID  as int,                        
       @intJobRunLogID  as int,                        
       @intTestMode  as int,                        
       @intAuditMode  as int,                        
       @intTrackChanges as int,
	   @intDebugMode as int = 0,
	   @intDebugCID as int = 0                          
      )                        
                        
                        
As                        
Begin                        
                        
/******************************************************************                        
Purpose : This Proc will run job-specific logic for LHI Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 11/9/2021                    
                        
History :                        
                          
Notes :                       
                        
*******************************************************************/                        
     
Declare @intError    int                        
Declare @varMessage    varchar(255)                        
Declare @varSPName    varchar(50)                        
                        
Declare @varStoredProc   varchar(200)                        
Declare @varLogMsg    varchar(500)                        
Declare @vcRegValue    varchar(255)                          
Declare @RunDate    datetime
Declare @key     varchar(30)                          
Declare @intArchiveLoadLogID int    
declare @BeginExtractDate datetime
declare @EndExtractDate datetime    
declare @JobRunDatesTableID int      
declare @UpdateJobDataConfig bit
declare @JobDataConfigDetailID int
declare @DivisionNumber varchar(255)   
declare @ExcludeDivisionNumbers bit
declare @IncludeDivisionNumbers bit
declare @DivisionNumberCount int = 0
          
/*                        
 Declare @intClientID  int                        
 Declare @intJobID   int                        
 Declare @intJobRunLogID  int                        
 Declare @intTestMode  int                        
 Declare @intAuditMode  int                        
 Declare @intTrackChanges int                        
                        
 Set  @intClientID  = 20015                        
 SET  @intJobID    = 1766                        
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 1                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                        
                        
                        
Set @varStoredProc = object_name(@@procid)                        



                        
/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
Set @varLogMsg = 'Set Run Date'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'JobRunDate',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),GetDate(),112))                        
End                        
Else                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),Cast (@vcRegValue As DateTime),112))                        
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@RunDate,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End                        

/******************************************************************                        
  Set ExcludeDivisionNumbers                        
*******************************************************************/                         
Set @varLogMsg = 'Set ExcludeDivisionNumbers'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'ExcludeDivisionNumbers',                        
      @vcRegValue OUTPUT                        

if @vcRegValue is null or ISNUMERIC(@vcRegValue) = 0
begin
	select @ExcludeDivisionNumbers = 0
end
else
begin
	select @ExcludeDivisionNumbers = convert(bit,@vcRegValue)
end
                               
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@ExcludeDivisionNumbers)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End      

/******************************************************************                        
  Set IncludeDivisionNumbers                        
*******************************************************************/                         
Set @varLogMsg = 'Set IncludeDivisionNumbers'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'IncludeDivisionNumbers',                        
      @vcRegValue OUTPUT                        

if @vcRegValue is null or ISNUMERIC(@vcRegValue) = 0
begin
	select @IncludeDivisionNumbers = 0
end
else
begin
	select @IncludeDivisionNumbers = convert(bit,@vcRegValue)
end
                               
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@IncludeDivisionNumbers)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End      

/******************************************************************                        
  Set DivisionNumber                        
*******************************************************************/                         
Set @varLogMsg = 'Set DivisionNumber'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'DivisionNumbers',                        
      @vcRegValue OUTPUT                        

select @DivisionNumber = @vcRegValue
                               
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@DivisionNumber,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End       


create table #Divisions
(
	DivisionNumber	int
)

if ltrim(rtrim(@DivisionNumber)) != '-1'
begin
	insert into #Divisions
	select convert(int,items) as DivisionNumber
	from split(@DivisionNumber,',')


end



/******************************************************************                        
  Set UpdateJobDataConfig                       
*******************************************************************/                         
Set @varLogMsg = 'Set UpdateJobDataConfig'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'UpdateJobDataConfig',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or isnumeric(@vcRegValue) = 0)                        
Begin                        
 Set @UpdateJobDataConfig = 0                 
End                        
Else                        
Begin                        
 Set @UpdateJobDataConfig = convert(bit,@vcRegValue )                        
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@RunDate,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End    

/******************************************************************                        
  Set JobDataConfigDetailID                        
*******************************************************************/                         
Set @varLogMsg = 'Set JobDataConfigDetailID'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'JobDataConfigDetailID',                        
      @vcRegValue OUTPUT                        

If (@vcRegValue Is Null or isnumeric(@vcRegValue) = 0)                        
Begin                        
 Set @JobDataConfigDetailID = 0                 
End                        
Else                        
Begin                        
 Set @JobDataConfigDetailID = convert(int,@vcRegValue )                        
End  

Set @vcRegValue = NULL                        
                      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End       

--declare @BasRunDate datetime = dateadd(dd,-1,convert(datetime,@runDate))

--select @EndExtractDate = @BasRunDate
--select @BeginExtractDate = dateadd(dd,-13,@EndExtractDate)

--select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))
--select @LastBASRunDate = dateadd(dd,-14,@BasRunDate)

--Set @varLogMsg = 'Set Begin Extract Date'                         

--Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@BeginExtractDate,101)                        
                        
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

--Set @varLogMsg = 'Set End Extract Date'                         

--Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@EndExtractDate,101)                        
                        
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

--Set @varLogMsg = 'Set Last Run Date'                         

--Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@LastBASRunDate,101)                        
                        
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           


/*************************************************************************                          
 Get Last Load Loag Id                        
*************************************************************************/                          
                          
Exec sp_mapGetDBRegValue @intClientID,                           
 @intJobID,                           
 'RestoreArchiveFromLoadLogID',                          
 @vcRegValue OUTPUT                          
                                 
Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                          
          

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)

Select Distinct IA.MapJobId, IA.ClaimID, IA.PolicyID, IP.EligibilityGroupLabelCode as PEG
into #PolicyPEG
From DataIOIndividualAgreement_232 IA 
Left Join DataIOIndividualPlan_232 IP          
	On IP.mapJobID = IA.mapJobID          
	And IP.ClaimID = IA.ClaimID
Where IA.MapJobID = @intJobID


/******************************************************************
*******************************************************************/

Declare @WeekBeginDay as varchar(20) = 'Sunday'
Declare @WeekDaysOnly as bit = 1
Declare @ExcludeTaxComponent as bit = 1
Declare @ExcludeFCOMComponent as bit = 1
Declare @ExcludeSCOMComponent as bit = 1
Declare @ExcludeRCOMComponent as bit = 1

Declare @BasRunDate datetime
declare @LastBASRunDate datetime                

/* Get Previous Week Dates */ 
Set @BeginExtractDate = 
	Case 
	When @WeekBeginDay = 'Monday'	 Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -7) /* Monday    */
	When @WeekBeginDay = 'Tuesday'	 Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -6)	/* Tuesday   */
	When @WeekBeginDay = 'Wednesday' Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -5)	/* Wednesday */
	When @WeekBeginDay = 'Thursday'  Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -4)	/* Thursdaty */
	When @WeekBeginDay = 'Friday'	 Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -3)	/* Friday	  */
	When @WeekBeginDay = 'Saturday'  Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -2)	/* Saturday   */	  
	When @WeekBeginDay = 'Sunday'	 Then DATEADD(wk, DATEDIFF(wk, 0,@RunDate), -1)	/* Sunday     */
	End  

if DateDiff(day,@BeginExtractDate, @runDate) < 7  
	Set @BeginExtractDate = DATEADD(WEEK,-1, @BeginExtractDate)

select @BeginExtractDate = dateadd(week,-1, @BeginExtractDate)

Set @EndExtractDate =  DATEADD(DAY,13, @BeginExtractDate)

Set @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@EndExtractDate)))
Set @LastBASRunDate = dateadd(dd,-7,@BasRunDate)

Select @RunDate as RunDate, @WeekBeginDay as WeekBeginDay 

/* Reporting period Dates */ 
Set @varLogMsg  = (
Select 
'01. PAYWEEK: '  + DATENAME (WEEKDAY , @BeginExtractDate ) +' - '+  DATENAME ( WEEKDAY , @EndExtractDate )									+ CHAR(13)+CHAR(10) +
'02. ' + Case when @WeekDaysOnly = 0 then 'Calculation using 7 day week' when @WeekDaysOnly = 1 then  'Calculation using 5 day week' End	+ CHAR(13)+CHAR(10) +
'03. Begin Extract Date: '  + DATENAME ( WEEKDAY , @BeginExtractDate )  + ' - ' + Format(@BeginExtractDate, 'yyyy-MM-dd')					+ CHAR(13)+CHAR(10) +
'04. End Extract Date: '  + DATENAME ( WEEKDAY , @EndExtractDate )  + ' - ' + Format(@EndExtractDate, 'yyyy-MM-dd')							+ CHAR(13)+CHAR(10) +
'05. Bas Run Date: '  + DATENAME ( WEEKDAY , @BasRunDate )  + ' - ' + Format(@BasRunDate, 'yyyy-MM-dd hh:mm:ss') 
)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


Set @varLogMsg  = (
Select
'06. Last BAS Run Date: '  + DATENAME ( WEEKDAY , @LastBASRunDate )  + ' - ' + Format(@LastBASRunDate, 'yyyy-MM-dd hh:mm:ss')				+ CHAR(13)+CHAR(10) +  
'07. Exclude Tax Component: ' + (Select Case when  @ExcludeTaxComponent = 1 then 'True' Else 'False' End)									+ CHAR(13)+CHAR(10) +
'08. Exclude FCOM Component: ' + (Select Case when  @ExcludeFCOMComponent = 1 then 'True' Else 'False' End)									+ CHAR(13)+CHAR(10) +
'09. Exclude RCOM Component: ' + (Select Case when  @ExcludeRCOMComponent = 1 then 'True' Else 'False' End)									+ CHAR(13)+CHAR(10) +
'10. Exclude SCOM Component: ' + (Select Case when  @ExcludeSCOMComponent = 1 then 'True' Else 'False' End) 
)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
/******************************************************************
*******************************************************************/
Declare @MinBeginDate datetime    
Declare @MaxEnddate datetime

Select 
	@MinBeginDate	= DateAdd(Day,-7,Min(isnull(CPD.BeginDate,DateAdd(week,-260,@BeginExtractDate)))), 
	@MaxEnddate		= DateAdd(Day,7,Max(isnull(CPD.Enddate,DateAdd(week,52,@EndExtractDate)))) 
from DataIOClaimPaymentDetail_232 CPD 

	Inner Join DataIOClaimPayment_232 CP                    
	On  CP.mapJobID = CPD.MapJobID
	And CP.ClaimID = CPD.ClaimID                    
	And CP.ClaimPaymentID = CPD.ClaimPaymentID   

	Inner Join #PolicyPEG PEG 
	on PEG.mapJobID = CPD.MapJobID
	And PEG.ClaimID = CPD.ClaimID

Where 
	CPD.MapJobID = @intJobID
	And CP.ExtractDate > @LastBASRunDate
	AND CP.ExtractDate <= @BasRunDate


/*******************************************************
Build Weekly pay-periods:  Weekly Begin & End dates
********************************************************/
declare @Index int = 0
declare @MaxInt int = 620
declare @IndexBeginDate datetime
declare @IndexEndDate datetime
declare @IndexLastBASRunDate datetime

create table #Dates
(
	DateID			int identity(1,1),
	BeginDate		Date,
	EndDate			Date,
	NumberOfDays	int
)

/*********************************************/
select @IndexBeginDate		= dateadd(dd,7,@BeginExtractDate)
select @IndexEndDate		= @EndExtractDate
select @IndexLastBASRunDate = @LastBASRunDate
/*********************************************/
--Select @IndexEndDate, @MaxEnddate

while (@IndexEndDate <= @MaxEnddate) or @Index = 0
begin

	insert into #Dates 
		select @IndexBeginDate, @IndexEndDate,	datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

	Set @IndexBeginDate			= dateadd(dd,7,@IndexBeginDate)
	Set @IndexEndDate			= dateadd(dd,7,@IndexEndDate)
	Set @IndexLastBASRunDate	= dateadd(dd,7,@IndexLastBASRunDate)

	Set @Index = @Index + 1
end

/*********************************************/
select @IndexBeginDate = @BeginExtractDate
select @IndexEndDate = dateadd(day,-7,@EndExtractDate)
select @IndexLastBASRunDate = @LastBASRunDate
/*********************************************/
--Select @IndexBeginDate, @MinBeginDate

while (@IndexBeginDate >= @MinBeginDate)
begin

	insert into #Dates 
		select @IndexBeginDate, @IndexEndDate,	datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

	Set @IndexBeginDate			= dateadd(dd,-7,@IndexBeginDate)
	Set @IndexEndDate			= dateadd(dd,-7,@IndexEndDate)
	Set @IndexLastBASRunDate	= dateadd(dd,-7,@IndexLastBASRunDate)

	Set @Index = @Index + 1
end

/*******************************************************
Build A List of Calender Days, Each individual Day 
********************************************************/
declare @Index2 int = 0
declare @MaxInt2 int = @MaxInt * 7 
declare @IndexBeginDate2 datetime

select @IndexBeginDate2 = (Select Max(EndDate) from #Dates)

create table #CalenderDays
(
	DateID			int identity(1,1),
	Date			Date,
	UnitDays		int
)

while (@IndexBeginDate2 >= (Select Min(BeginDate) from #Dates))
begin
	
	if @WeekDaysOnly = 0 
		insert into #CalenderDays select @IndexBeginDate2, 1
	else
		if DateName(Weekday,@IndexBeginDate2) Not in ('Saturday','Sunday') 
		insert into #CalenderDays select @IndexBeginDate2, 1

	Set @IndexBeginDate2		= dateadd(dd,-1,@IndexBeginDate2)
	Set @Index2 = @Index2 + 1
end

/*******************************************************
Join the Calender Days to their Weekly Begin & End dates 
********************************************************/
Select 
	CD.Date,
	D.BeginDate,
	D.EndDate,
	CD.UnitDays
into #CalenderWeeks
	from #CalenderDays CD
	Join #Dates D on Date between BeginDate  and EndDate

Set @varLogMsg = 'Build #CalenderWeeks'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Get NPP DATA
 ****************************************************************************************************************/
 Select
	Cast(CPD.ExtractDate as Date) as ExtractDate,
	CPD.mapJobId, 
	CPD.ClaimID,	
	CPD.ClaimPaymentID,
	CPD.ComponentCode,
	Cast(CPD.BeginDate as Date) as NPP_BeginDate,
	Cast(CPD.EndDate as Date) as NPP_EndDate
into #TmpNPP
from DataIOClaimPaymentDetail_232 CPD

	Inner Join #PolicyPEG PEG 
	on PEG.mapJobID = CPD.MapJobID
	And PEG.ClaimID = CPD.ClaimID 

where CPD.MapJobID = @intJobID
	And CPD.ExtractDate > @LastBASRunDate
	AND CPD.ExtractDate <= @BasRunDate
	and CPD.ComponentCode in  ('NPP')
 
--------------------------------------
Select T.ExtractDate, T.mapJobId, T.ClaimID, ClaimPaymentID, CD.Date
into #TmpNPP_Days
From #TmpNPP T
 Join #CalenderDays CD on CD.Date Between T.NPP_BeginDate and T.NPP_EndDate
Group by T.ExtractDate,	T.mapJobId,	T.ClaimID, ClaimPaymentID, CD.Date
--------------------------------------

 Set @varLogMsg = 'Get Data for Non-Pay Days'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Get breakdown of the Daily Pay Rates
****************************************************************************************************************/

Select
	Cast(CPD.ExtractDate as Date) as ExtractDate,
	CPD.mapJobId,
	CPD.ClaimID,	
	CPD.ClaimPaymentID,
	CPD.ComponentCode,
	COMPRef.ComponentCategoryCode,
	Cast(CPD.BeginDate as Date) as Comp_BeginDate,
	Cast(CPD.EndDate as Date) as Comp_EndDate,

	case 
		when @WeekDaysOnly = 0
			then DateDiff(day,CPD.BeginDate,CPD.EndDate) +1  
		else
			(DATEDIFF(dd, CPD.BeginDate, CPD.EndDate) + 1) -(DATEDIFF(wk, CPD.BeginDate, CPD.EndDate) * 2) -(CASE WHEN DATENAME(dw, CPD.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, CPD.EndDate) = 'Saturday' THEN 1 ELSE 0 END)
		end as TotalPayDays,

	Sum( Case when NPP_D.Date is null then 0 else 1 end )  as TotalNonPayDays,

	CPD.ComponentAmount,

	Cast(Null as int)  as TotalDays,
	Cast(Null as DECIMAL(18,4)) as DayRate	
	,Cast(Null as DECIMAL(18,4)) as FinalClaimPaymentAmount	

into #TmpPayData_1
from DataIOClaimPaymentDetail_232 CPD

	INNER JOIN basComponentRefTable_232 COMPRef                          
	ON CPD.ComponentCode = COMPRef.ComponentCode 
	And CPD.mapJobID = COMPRef.mapJobID    

	Left Join #TmpNPP_Days NPP_D 
		On CPD.ExtractDate = NPP_D.ExtractDate 
		and	CPD.mapJobId = NPP_D.mapJobId
		and	CPD.ClaimID = NPP_D.ClaimID
		and NPP_D.Date Between CPD.BeginDate and CPD.EndDate
	
	Inner Join #PolicyPEG PEG 
	on PEG.mapJobID = CPD.MapJobID
	And PEG.ClaimID = CPD.ClaimID 

where CPD.MapJobID = @intJobID
	AND CPD.ExtractDate > @LastBASRunDate
	AND CPD.ExtractDate <= @BasRunDate
	AND CPD.ComponentCode not in  ('EP','NPP', 'MIN', 'OVPR')

	AND isNull(COMPRef.FinancialCategoryCode,'') != 'TAX'
	AND COMPRef.ComponentTypeCode != 'IRL'
	
Group by CPD.ExtractDate, CPD.mapJobId, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode, COMPRef.ComponentCategoryCode, CPD.BeginDate,  CPD.EndDate, CPD.ComponentAmount

--------------------------------------------------
--------------------------------------------------
Insert into #TmpPayData_1

Select Distinct
	Cast(CPD.ExtractDate as Date) as ExtractDate,
	CPD.mapJobID,
	CPD.ClaimID,
	CPD.ClaimPaymentID,
	CPD.ComponentCode,
	COMPRef.ComponentCategoryCode,
	Cast(CP.PaymentPeriodBeginDate as Date) as Comp_BeginDate,
	Cast(CP.PaymentPeriodEndDate as Date) as Comp_EndDate,


	-- NPP.TotalNonPayDays,
	case 
		when @WeekDaysOnly = 0
			then DateDiff(day,CP.PaymentPeriodBeginDate,CP.PaymentPeriodEndDate) +1  
		else
			(DATEDIFF(dd, CP.PaymentPeriodBeginDate, CP.PaymentPeriodEndDate) + 1) -(DATEDIFF(wk, CP.PaymentPeriodBeginDate, CP.PaymentPeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, CP.PaymentPeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, CP.PaymentPeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END)
		end as TotalPayDays,
	Sum( Case when NPP_D.Date is null then 0 else 1 end )  as TotalNonPayDays,

	CPD.ComponentAmount,

	Cast(Null as int)  as TotalDays,
	Cast(Null as DECIMAL(18,4)) as DayRate

	,CP.ClaimPaymentAmount as FinalClaimPaymentAmount

from DataIOClaimPaymentDetail_232 CPD

	Inner Join DataIOClaimPayment_232 CP                    
	On  CP.mapJobID = CPD.mapJobID
	And CP.ClaimID = CPD.ClaimID                    
	And CP.ClaimPaymentID = CPD.ClaimPaymentID 
	
	INNER JOIN basComponentRefTable_232 COMPRef                          
	ON CPD.ComponentCode = COMPRef.ComponentCode 
	And CPD.mapJobID = COMPRef.mapJobID     

	Left Join #TmpNPP_Days NPP_D 
		On CPD.ExtractDate = NPP_D.ExtractDate 
		and	CPD.mapJobId = NPP_D.mapJobId
		and	CPD.ClaimID = NPP_D.ClaimID
		and CPD.ClaimPaymentID = NPP_D.ClaimPaymentID
		and NPP_D.Date Between CP.PaymentPeriodBeginDate and CP.PaymentPeriodEndDate

	Inner Join #PolicyPEG PEG 
	on PEG.mapJobID = CPD.MapJobID
	And PEG.ClaimID = CPD.ClaimID 

Where
	CPD.mapJobID = @intJobID 
	AND CPD.ExtractDate > @LastBASRunDate
	AND CPD.ExtractDate <= @BasRunDate  
	AND isNull(CPD.ComponentCode,'') in ('OVPR')

Group by CPD.ExtractDate, CPD.mapJobId, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode, COMPRef.ComponentCategoryCode, CP.PaymentPeriodBeginDate,  CP.PaymentPeriodEndDate, CPD.ComponentAmount, CP.ClaimPaymentAmount
	
Set @varLogMsg = 'Get breakdown of the Daily Pay Rates'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Update 	#TmpPayData_1 
set 
	TotalDays = TotalPayDays - TotalNonPayDays, 
	DayRate =	Case
				when TotalPayDays > TotalNonPayDays Then ComponentAmount / (TotalPayDays - TotalNonPayDays) 
				Else 0 End

/***************************************************************************************************************
Group the Data into Pay weeks 
 ****************************************************************************************************************/
	Select x1.mapJobID, x1.ClaimID, x1.ClaimPaymentID, x1.ComponentCode
	into #ClaimsWithOVPR 
	from DataIOClaimPaymentDetail_232 x1 	
			Join DataIOClaimPayment_232 x2
			on  x1.mapJobID  = x2.mapJobID
			and x1.ClaimID  = x2.ClaimID
			and x1.ClaimPaymentID = x2.ClaimPaymentID
			and x2.ClaimPaymentAmount >= 0 
		where x1.mapJobID = @intJobID
		and x1.ComponentCode = 'OVPR' 
		Group by x1.mapJobID, x1.ClaimID, x1.ClaimPaymentID, x1.ComponentCode


  Select   
	CPD.ExtractDate,	
	CPD.mapJobId,	
	CPD.ClaimID,	
	CPD.ClaimPaymentID,
	Cast(Days.Date as Date) as PayDay, 

	Days.BeginDate as Pay_Wk_BeginDate,	
	Days.EndDate as Pay_Wk_EndDate,	

	Sum( Case when CPD.ComponentCode in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end) as BEN_Amount,   
	Sum( Case when CPD.ComponentCode Not in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end) as OFF_Amount, 

		Case when 
			(Sum( Case when CPD.ComponentCode in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end))
			<
			(Sum( Case when CPD.ComponentCode Not in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end) * -1)
		Then 0.00
		else 
			(Sum( Case when CPD.ComponentCode in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end))
			+
			(Sum( Case when CPD.ComponentCode Not in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end))
		End as DailyAmount, 
				
		case when OVPRFlag.ComponentCode is not null and MinFlag.ComponentCode is null then
		((Sum( Case when CPD.ComponentCode in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end))
			+
		(Sum( Case when CPD.ComponentCode Not in ('BB', 'PBB', 'RBB') then CPD.DayRate else 0.00 end))) * -1
		Else 
		0.00
		end
		as AdjustOverpaymentDailyAmount 

		,Cast(Null as DECIMAL(18,4)) as PayDayAddjustment 
		,0 as NumPaydays

into #TmpPayData_2
From #TmpPayData_1 CPD
	join #CalenderWeeks Days on  Days.Date Between Comp_BeginDate and Comp_EndDate

	Left Join #TmpNPP_Days NPP_D 
		On CPD.ExtractDate = NPP_D.ExtractDate 
		and	CPD.mapJobId = NPP_D.mapJobId
		and	CPD.ClaimID = NPP_D.ClaimID
		and CPD.ClaimPaymentID = NPP_D.ClaimPaymentID
		and NPP_D.Date =  Days.Date
		
	Left Join #ClaimsWithOVPR OVPRFlag
	On OVPRFlag.mapJobId = CPD.mapJobId
	and OVPRFlag.ClaimID = CPD.ClaimID
	and OVPRFlag.ClaimPaymentID = CPD.ClaimPaymentID 
	
	Left Join 
		(	Select mapJobID, ClaimID, ClaimPaymentID, ComponentCode 
			from DataIOClaimPaymentDetail_232 
			where mapJobID = @intJobID
			and ComponentCode = 'MIN' 
			Group by mapJobID, ClaimID, ClaimPaymentID, ComponentCode
		) as MinFlag
	On MinFlag.mapJobId = CPD.mapJobId
	and MinFlag.ClaimID = CPD.ClaimID
	and MinFlag.ClaimPaymentID = CPD.ClaimPaymentID 
 
where NPP_D.Date is null
Group by 
	CPD.ExtractDate, CPD.mapJobId, CPD.ClaimID, CPD.ClaimPaymentID, Days.Date, Days.BeginDate, Days.EndDate, OVPRFlag.ComponentCode, MinFlag.ComponentCode

Set @varLogMsg = 'Group the Data into Pay weeks'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Adjust Overpayment Daily Amounts 
Where the clam has a negitive AdjustOverpaymentDailyAmount
and the Claim Payment Amount is showing 0.00 (Claim Payment Table) 
****************************************************************************************************************/
Set @varLogMsg = 'Adjust Overpayment Daily Amounts'

Select ClaimID, ClaimPaymentID 
into #MakeAdjustmentToOverpayment
from #TmpPayData_2 
where AdjustOverpaymentDailyAmount > 0 
Group by ClaimID, ClaimPaymentID


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


Update T2 

	set T2.PayDayAddjustment = case when DailyAmount > 0.00 and T2.AdjustOverpaymentDailyAmount < 0 then FCP.FinalClaimPaymentAmount else T2.PayDayAddjustment End
	,T2.NumPaydays = case when DailyAmount > 0.00 and T2.AdjustOverpaymentDailyAmount < 0 then PD.numPaydays else T2.NumPaydays End 

	From #TmpPayData_2 T2

	Join (	Select ClaimID, ClaimPaymentID, FinalClaimPaymentAmount 
			from  #TmpPayData_1 
			where ComponentCode = 'OVPR'  
			Group by ClaimID, ClaimPaymentID, FinalClaimPaymentAmount
			) as FCP 
	On T2.ClaimID = FCP.ClaimID
	and T2.ClaimPaymentID = FCP.ClaimPaymentID 


	Join (	Select ClaimID, ClaimPaymentID, count(ClaimID) as numPaydays 
			from #TmpPayData_2  
			where AdjustOverpaymentDailyAmount < 0 
			Group by ClaimID, ClaimPaymentID
			) as PD
	On T2.ClaimID = PD.ClaimID
	and T2.ClaimPaymentID = PD.ClaimPaymentID 

	Join #MakeAdjustmentToOverpayment AO
		On T2.ClaimID = AO.ClaimID
	and T2.ClaimPaymentID = AO.ClaimPaymentID 


Update T2
Set OFF_Amount = OFF_Amount + AdjustOverpaymentDailyAmount +  Cast((isnull(PayDayAddjustment / NumPaydays,0)) as DECIMAL(18,4)), 
	DailyAmount = 
			Case when AdjustOverpaymentDailyAmount > 0 
			Then  DailyAmount 
			Else DailyAmount + AdjustOverpaymentDailyAmount + Cast((isnull(PayDayAddjustment / NumPaydays,0)) as DECIMAL(18,4)) 
			End
	,AdjustOverpaymentDailyAmount = AdjustOverpaymentDailyAmount +  Cast((isnull(PayDayAddjustment / NumPaydays,0)) as DECIMAL(18,4))

From #TmpPayData_2 T2

	Join (	Select ClaimID, ClaimPaymentID 
			from #TmpPayData_2 
			where AdjustOverpaymentDailyAmount > 0 
			Group by ClaimID, ClaimPaymentID ) as Addoffset 
	On T2.ClaimID = Addoffset.ClaimID
	and T2.ClaimPaymentID = Addoffset.ClaimPaymentID 

	Join DataIOClaimPayment_232 CP
	On CP.mapJobId = T2.mapJobId
	and CP.ClaimID = T2.ClaimID
	and CP.ClaimPaymentID = T2.ClaimPaymentID 
	and CP.ClaimPaymentAmount >= 0.00

	Join #MakeAdjustmentToOverpayment AO
	On T2.ClaimID = AO.ClaimID
	and T2.ClaimPaymentID = AO.ClaimPaymentID 
			  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Final Pay week Data
 ****************************************************************************************************************/

Select 
	ROW_NUMBER() OVER(PARTITION BY CPD.ClaimID ORDER BY Pay_Wk_BeginDate DESC) AS Week_NUMBER,
	CPD.ExtractDate,	
	CPD.mapJobId,	
	CPD.ClaimID,
	-- CPD.ClaimPaymentID,		
	Pay_Wk_BeginDate,	
	Pay_Wk_EndDate,	
	Cast(ROUND(Sum(DailyAmount), 2) as decimal (18,2)) as WeeklyAmount
	,convert(decimal(15,2),0) as Rounding_Adjustment 
into #TmpPayData_Final
From #TmpPayData_2 CPD
Group by ExtractDate, mapJobId,	ClaimID, Pay_Wk_BeginDate, Pay_Wk_EndDate -- ,CPD.ClaimPaymentID


Set @varLogMsg = 'Final Pay week Data'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Get Rounding Adjustment amounts  
 ****************************************************************************************************************/
 	Select
		Cast(CPD.ExtractDate as Date) as ExtractDate,
		CPD.ClaimID,
		Sum(CPD.ComponentAmount) as Total_Claim_Amount
	into #Total_ClaimAmounts
	from DataIOClaimPaymentDetail_232 CPD

		INNER JOIN basComponentRefTable_232 COMPRef                          
		ON CPD.ComponentCode = COMPRef.ComponentCode 
		And CPD.mapJobID = COMPRef.mapJobID  

		Inner Join #PolicyPEG PEG 
		on PEG.mapJobID = CPD.MapJobID
		And PEG.ClaimID = CPD.ClaimID

	where CPD.MapJobID = @intJobID
		AND CPD.ExtractDate > @LastBASRunDate
		AND CPD.ExtractDate <= @BasRunDate
		AND CPD.ComponentCode not in  ('EP','NPP') 
	
		AND isNull(COMPRef.FinancialCategoryCode,'') != 'TAX'
		AND COMPRef.ComponentTypeCode != 'IRL'

	Group by CPD.ExtractDate, CPD.ClaimID 
	---------------------------------------
	---------------------------------------
	Select
		ExtractDate,
		ClaimID,
		Sum(WeeklyAmount) as Calculated_Claim_Amount
	into #Total_CalculatedAmounts
	from #TmpPayData_Final
	Group by ExtractDate, ClaimID 
	---------------------------------------
	---------------------------------------
	Select ACA.*, CCA.Calculated_Claim_Amount,	 ACA.Total_Claim_Amount - CCA.Calculated_Claim_Amount  Rounding_Adjustment
	into #Rounding_Adjustment
	from #Total_ClaimAmounts ACA
		Left Join #Total_CalculatedAmounts CCA
		On ACA.ExtractDate = CCA.ExtractDate
		and ACA.ClaimID =  CCA.ClaimID
	---------------------------------------
	---------------------------------------

update PDF
set PDF.Rounding_Adjustment = RA.Rounding_Adjustment
from #TmpPayData_Final PDF

	Left Join #Rounding_Adjustment RA 
	on PDF.ExtractDate = RA.ExtractDate
	and PDF.ClaimID = RA.ClaimID

	Join (
		Select min(Week_number) as Week_number, ExtractDate, ClaimID 
		from #TmpPayData_Final 
		Where WeeklyAmount > 1 
		group by ExtractDate, ClaimID) T
	on PDF.ExtractDate = T.ExtractDate
	and PDF.ClaimID = T.ClaimID
	and PDF.Week_number = T.Week_number

Set @varLogMsg = 'Get Rounding Adjustment amounts '
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/***************************************************************************************************************
Group the Data into Pay weeks with ComponentCode
****************************************************************************************************************/
  Select   
	CPD.ExtractDate,	
	CPD.mapJobId,	
	CPD.ClaimID,	
	CPD.ClaimPaymentID,	
	CPD.ComponentCode,
	CPD.ComponentCategoryCode,
	Cast(Days.Date as Date) as PayDay, 

	Days.BeginDate as Pay_Wk_BeginDate,	
	Days.EndDate as Pay_Wk_EndDate,	

	Sum(CPD.DayRate) as DailyAmount

into #TmpPayData_3
 From #TmpPayData_1 CPD
	join #CalenderWeeks Days on  Days.Date Between Comp_BeginDate and Comp_EndDate

	Left Join #TmpNPP_Days NPP_D 
		On CPD.ExtractDate = NPP_D.ExtractDate 
		and	CPD.mapJobId = NPP_D.mapJobId
		and	CPD.ClaimID = NPP_D.ClaimID
		and CPD.ClaimPaymentID = NPP_D.ClaimPaymentID
		and NPP_D.Date =  Days.Date

where NPP_D.Date is null

Group by 
	CPD.ExtractDate, CPD.mapJobId, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode, CPD.ComponentCategoryCode, Days.Date, Days.BeginDate, Days.EndDate

Set @varLogMsg = 'Group the Data into Pay weeks with ComponentCode'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Adjust Overpayment Daily Amounts for ComponentCode = 'OVPR'  
Where the clam has a negitive AdjustOverpaymentDailyAmount
and the Claim Payment Amount is showing 0.00 (Claim Payment Table) 
****************************************************************************************************************/


Update T3
Set T3.DailyAmount = T3.DailyAmount + Addoffset.AdjustOverpaymentDailyAmount
From #TmpPayData_3 T3

	Join (	Select ClaimID, ClaimPaymentID, PayDay, AdjustOverpaymentDailyAmount  
			from #TmpPayData_2 
			where AdjustOverpaymentDailyAmount <> 0 
	) as Addoffset 

	On T3.ClaimID = Addoffset.ClaimID
	and T3.ClaimPaymentID = Addoffset.ClaimPaymentID 
	and T3.PayDay = Addoffset.PayDay
	  
	Join DataIOClaimPayment_232 CP
	On CP.mapJobId = T3.mapJobId
	and CP.ClaimID = T3.ClaimID
	and CP.ClaimPaymentID = T3.ClaimPaymentID 
	and CP.ClaimPaymentAmount >= 0.00

	Join #MakeAdjustmentToOverpayment AO
	On T3.ClaimID = AO.ClaimID
	and T3.ClaimPaymentID = AO.ClaimPaymentID 

where T3.ComponentCode = 'OVPR'  


/*******************************************************
Final Pay week Data  with ComponentCode
********************************************************/
Select 
	ROW_NUMBER() OVER(PARTITION BY CPD.ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode ORDER BY Pay_Wk_BeginDate DESC) AS Week_NUMBER,
	CPD.ExtractDate,	
	CPD.mapJobId,	
	CPD.ClaimID,
	CPD.ClaimPaymentID,
	CPD.ComponentCode,	
	CPD.ComponentCategoryCode,
	Pay_Wk_BeginDate,	
	Pay_Wk_EndDate,	
	Cast(ROUND(Sum(DailyAmount), 2) as decimal (18,2)) as WeeklyAmount
	,convert(decimal(15,2),0) as Rounding_Adjustment 
into #TmpPayData_Final_Components
From #TmpPayData_3 CPD
Group by ExtractDate, mapJobId,	ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode, CPD.ComponentCategoryCode, Pay_Wk_BeginDate, Pay_Wk_EndDate
	
Set @varLogMsg = 'Final Pay week Data  with ComponentCode'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************************************************************************
Get Rounding Adjustment amounts  with ComponentCode
 ****************************************************************************************************************/

 	Select
		Cast(ExtractDate as Date) as ExtractDate,
		ClaimID,
		CPD.ComponentCode, 
		Sum(CPD.ComponentAmount) as Total_Component_Amount
	into #Total_ClaimAmounts_Components
	from DataIOClaimPaymentDetail_232 CPD
	where MapJobID = @intJobID
		And CPD.ExtractDate > @LastBASRunDate
		AND CPD.ExtractDate <= @BasRunDate
	and ComponentCode not in  ('EP','NPP') 
	Group by CPD.ExtractDate, CPD.ClaimID, CPD.ComponentCode 

	---------------------------------------
	---------------------------------------

	Select
		ExtractDate,
		ClaimID,
		ComponentCode, 
		Sum(WeeklyAmount) as Calculated_Component_Amount
	into #Total_CalculatedAmounts_Components
	from #TmpPayData_Final_Components
	Group by ExtractDate, ClaimID, ComponentCode 

	---------------------------------------
	---------------------------------------

	Select ACA.*, CCA.Calculated_Component_Amount,	 ACA.Total_Component_Amount - CCA.Calculated_Component_Amount  Rounding_Adjustment
	into #Rounding_Adjustment_Components
	from #Total_ClaimAmounts_Components ACA
		Left Join #Total_CalculatedAmounts_Components CCA
		On ACA.ExtractDate = CCA.ExtractDate
		and ACA.ClaimID =  CCA.ClaimID
		and ACA.ComponentCode = CCA.ComponentCode

update PDF
	set PDF.Rounding_Adjustment = RA.Rounding_Adjustment
from #TmpPayData_Final_Components PDF

	Left Join #Rounding_Adjustment_Components RA 
	on PDF.ExtractDate = RA.ExtractDate
	and PDF.ClaimID = RA.ClaimID
	and PDF.ComponentCode = RA.ComponentCode

	Join (
		Select min(Week_number) as Week_number, ExtractDate, ClaimID, ComponentCode 
		from #TmpPayData_Final_Components  
		Where WeeklyAmount <> 0  
		group by ExtractDate, ClaimID, ComponentCode) T
	on PDF.ExtractDate = T.ExtractDate
	and PDF.ClaimID = T.ClaimID
	and PDF.ComponentCode = T.ComponentCode
	and PDF.Week_number = T.Week_number

Set @varLogMsg = 'Get Rounding Adjustment amounts  '
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************                        
DebugMode                    
*******************************************************************/
if @intDebugMode <> 0 and @intDebugCID <> 0 
Begin 

	Select '#TmpPayData_1',					* from #TmpPayData_1				where ClaimID =  @intDebugCID
	Select '#TmpPayData_2',					* from #TmpPayData_2				where ClaimID =  @intDebugCID Order by PayDay 
	Select '#TmpPayData_3',					* from #TmpPayData_3				where ClaimID =  @intDebugCID
	Select '#TmpPayData_Final',				* from #TmpPayData_Final			where ClaimID =  @intDebugCID 
	Select '#TmpPayData_Final_Components',	* from #TmpPayData_Final_Components where ClaimID =  @intDebugCID 
End 


/**********************************************************************
Get Rounding_Flag
********************************************************************* */
Set @varLogMsg = 'Get ArchiveLoadLogID: '
Declare @DoRoundingChecks as int

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'DoRoundingChecks', @vcRegValue OUTPUT
Set @DoRoundingChecks = cast(isnull(@vcRegValue,'0') as int)

Set @varLogMsg = @varLogMsg + Convert (VarChar(20),@RunDate,101)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                        
Validate Rounding Adjustment                      
*******************************************************************/ 
if @DoRoundingChecks = 1 
Begin 
	set @varMessage = 'Rounding_Adjustment outside of range. Check calculations!'
	if exists(Select ClaimID from #Rounding_Adjustment where  Rounding_Adjustment > 1.0 or  Rounding_Adjustment < -1.0)
		Begin 
			Insert Into DataIOGenericFMLA (mapJobID, mapJobRunLogID,mapDirectionFlag,mapSystemID,mapClientID,mapRecordType,mapActionCode,mapErrorCode,
			KeyField1, KeyField2
			)
			Select 
			@intJobID,              -- mapJobID                      
			@intJobRunLogID,            -- mapJobRunLogID          
			0,                -- mapDirectionFlag                      
			@intSystemID,             -- mapSystemID                      
			@intClientID,             -- mapClientID                                 
			'ER',               -- mapRecordType   (SR: Status Row, PR: Pay Row, SP: Status With Pay Row)                                   
			NULL,               -- mapActionCode                      
			NULL,               -- mapErrorCode   
			ClaimID,
			'Rounding_Adjustment'
			from #Rounding_Adjustment where  Rounding_Adjustment > 1.0 or  Rounding_Adjustment < -1.0
		End 

	set @varMessage = '(ComponentCode) Rounding_Adjustment outside of range. Check calculations!'
	if exists(Select ClaimID from #Rounding_Adjustment_Components where  Rounding_Adjustment > 1.0 or  Rounding_Adjustment < -1.0)
		Begin 
			Insert Into DataIOGenericFMLA (mapJobID, mapJobRunLogID,mapDirectionFlag,mapSystemID,mapClientID,mapRecordType,mapActionCode,mapErrorCode,
			KeyField1, KeyField2
			)
			Select 
			@intJobID,              -- mapJobID                      
			@intJobRunLogID,            -- mapJobRunLogID          
			0,                -- mapDirectionFlag                      
			@intSystemID,             -- mapSystemID                      
			@intClientID,             -- mapClientID                                 
			'ER',               -- mapRecordType   (SR: Status Row, PR: Pay Row, SP: Status With Pay Row)                                   
			NULL,               -- mapActionCode                      
			NULL,               -- mapErrorCode   
			ClaimID,
			'#Rounding_Adjustment_Components'
			from #Rounding_Adjustment_Components where  Rounding_Adjustment > 1.0 or  Rounding_Adjustment < -1.0
		End
	if 
		exists(Select ClaimID from #Rounding_Adjustment where  Rounding_Adjustment > 1.0 or  Rounding_Adjustment < -1.0)
		or
		exists(Select ClaimID from #Rounding_Adjustment_Components where  Rounding_Adjustment > 1.0 or  Rounding_Adjustment < -1.0)
	Begin
		RaisError(@varMessage, 16, 1) 
	End	
End  



/*******************************************************
Clean up temp tables 
********************************************************/
Drop table #CalenderDays
Drop table #CalenderWeeks
Drop table #TmpNPP
Drop Table #TmpPayData_2
Drop Table #TmpPayData_3

Drop Table #TmpNPP_Days

Drop Table #Total_ClaimAmounts
Drop Table #Total_CalculatedAmounts
Drop table #Rounding_Adjustment

Drop table #Total_ClaimAmounts_Components
Drop Table #Total_CalculatedAmounts_Components
Drop Table #Rounding_Adjustment_Components

Drop Table #ClaimsWithOVPR
Drop Table #MakeAdjustmentToOverpayment


/****************************************    
Building Temp Tables    
****************************************/    

select TaxPayerID as	EmployeeTaxpayerID, 
		EmployeeID,
		WorkLocationJurisdictionCode as WorkStateProvince,
		LoadRecordCreateTimestamp
into #TmpEmpIDDetails
from tcsindividualinfo_232
where mapJobID = @intJobID

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince
into #TmpEmpID
from #TmpEmpIDDetails
where LoadRecordCreateTimestamp = (select max(LoadRecordCreateTimestamp)
								from #TmpEmpIDDetails details2
								where #TmpEmpIDDetails.EmployeeTaxpayerID = details2.EmployeeTaxpayerID)

insert into #tmpEMPID
select Field1,
	Field2,
	null
from dbo.mapJobDataConfig
where mapJobDataConfigDetailID = @JobDataConfigDetailID
and mapJobID = @intjobid
and not exists (select *
				from #tmpEMPID
				where Field1 = EmployeeTaxpayerID)

if @UpdateJobDataConfig = 1
begin


	insert into mapper_config..mapJobDataConfig (mapJobDataConfigDetailID, mapClientID, mapJobID, ActiveConfiguration,Field1,Field2)
	select distinct @JobDataConfigDetailID,
		@intClientID,
		@intJobID,
		1,
		EmployeeTaxpayerID,
		EmployeeID
	from #tmpEMPID
	where not exists (select *
						from mapper_config..mapJobDataConfig
						where mapJobID = @intJobID
							and mapJobDataConfigDetailID = @JobDataConfigDetailID
							and Field1 = EmployeeTaxpayerID)

	delete
	from mapJobDataConfig
	where mapjobid = @intJobID
	and mapJobDataConfigDetailID = @JobDataConfigDetailID

	insert into mapJobDataConfig (mapJobDataConfigID, mapJobDataConfigDetailID, mapClientID, mapJobID, ActiveConfiguration,Field1,Field2)
	select mapJobDataConfigID,
		mapJobDataConfigDetailID,
		mapClientID,
		mapJobID,
		ActiveConfiguration,
		Field1,
		Field2
	from Mapper_Config..mapJobDataConfig
	where mapjobid = @intJobID
	and mapJobDataConfigDetailID = @JobDataConfigDetailID


end


select ClaimID,
	ClaimPaymentID,
	Comp_BeginDate,
	Comp_EndDate,
	case
		WHEN ComponentCategoryCode='BEN'  THEN                       
			'Gross Benefit'		
		WHEN ComponentCode in ('PER','MISCAD')  THEN                       
			'Gross Benefit'		
		WHEN ComponentCode in ('OVPR')  THEN
			'Overpayment'
	end as Category,
	ComponentCategoryCode,
	ComponentCode,
	case
		WHEN ComponentCategoryCode='BEN'  THEN                       
			ComponentAmount                   
		WHEN ComponentCode in ('PER','MISCAD')  THEN                       
			ComponentAmount
		else 
			0
	END as GrossWeeklyBenefit,
	CASE   --Overpayment amount                                          
		WHEN ComponentCode in ('OVPR')  THEN
			ComponentAmount
		else 
			0

 END as Overpayment                              
into #DetailByWeek	 
from #TmpPayData_1

update per
set Comp_BeginDate = ben.Comp_BeginDate,
	Comp_EndDate = ben.Comp_EndDate
from #DetailByWeek per
	inner join #DetailByWeek ben
		on per.ClaimID = ben.ClaimID
			and per.ClaimPaymentID = ben.ClaimPaymentID
			and ben.ComponentCategoryCode = 'BEN'
where per.ComponentCode in ('PER','MISCAD')


select ClaimID,
	Comp_BeginDate,
	Comp_EndDate,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit,
	convert(decimal(15,2),sum(Overpayment)) as Overpayment
into #SummaryByWeek
from #DetailByWeek
group by ClaimID,
	Comp_BeginDate,
	Comp_EndDate

Drop table #Dates



/******************************************************************                        
 Header Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Mapping'                        
                
Insert Into DataIOGeneric_232 (                        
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
 Field3
)

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'H',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode                
 'H1',     -- KeyField1                  
 'H1',     -- KeyField2                  
 'H1',     -- KeyField3                 
 'H',
 'UNUM-LEXINGTON MEDICAL',
 convert(varchar(10),@runDate,101)

/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Detail'                        
                
Insert Into DataIOGeneric_232 (                        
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
 KeyField3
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
,Field19)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DT',               -- mapRecordType                                   
 NULL,               -- mapActionCode  
 null,				-- mapErrorCode                    
             
 CP.SubscriberID,     -- KeyField1                  
 CAST(CP.ClaimID as Varchar) , -- KeyField2                  
 convert(varchar(10),GCWA.Comp_BeginDate,112) + '-' + convert(varchar(10),GCWA.Comp_EndDate,112),      -- KeyField3   
 CP.ClaimID,
 ltrim(rtrim(ME.NameLast)),
 ltrim(rtrim(ME.NameFirst)),
 ltrim(rtrim(isnull(ICI.EmployeeID,EID.EmployeeID))),
 stdClaimCov.PlanEarningsAmount,
 'W',
 convert(varchar(10),cli.LastWorkDate,101), 
 convert(varchar(10),cli.DisabilityBeginDate,101),
 convert(varchar(10),dateadd(dd,1,isnull(stdClaimCov.UserEliminationPeriodEndDate,stdClaimCov.PlanEliminationPeriodEndDate)),101),
 convert(varchar(10),cli.DisabilityCertifyEndDate,101),
 m.cli_currentstatus,
 m.cli_statusreason,
 convert(varchar(10),GCWA.Comp_BeginDate,101),
 convert(varchar(10),GCWA.Comp_EndDate,101),
 GCWA.GrossWeeklyBenefit,
 convert(decimal(15,2),GCWA.GrossWeeklyBenefit + GCWA.Overpayment),
 0,
 0,
 GCWA.Overpayment

From DataIOClaimPayment_232 CP                        
 Inner Join DataIOClaim_232 C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
	Inner Join DataIOClaimStatus_232 CS  
		On		C.SubscriberID = CS.SubscriberID  
			and	C.ClaimID = CS.ClaimID  
			and	C.mapJobID = CS.mapJobID  
			and	C.mapDirectionFlag = CS.mapDirectionFlag  
 Left JOIN car_CLI_BASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode
 Inner Join DataIOMember_232 ME                        
  On CP.SubscriberID = ME.SubscriberID                        
  And CP.mapJobID = ME.mapJobID                        
 Inner Join DataIOIndividualAgreement_232 IA                          
  On C.SubscriberID = IA.SubscriberID                          
  And C.ClaimID = IA.ClaimID                          
  And C.mapJobID = IA.mapJobID          
 Inner Join DataIOClaimantInfo_232 CLI          
  On CLI.SubscriberID = C.SubscriberID          
  And CLI.ClaimID = C.ClaimID          
  And CLI.mapJobID = C.mapJobID          
 INNER JOIN DataIOClaimPaymentDetail_232 CPD                       
  ON CP.SubscriberID = CPD.SubscriberID                      
  AND CP.ClaimID = CPD.ClaimID                      
  AND CP.mapJobID = CPD.mapJobID        
Inner Join DataIOInsuredClaimInfo_232 ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Inner Join #SummaryByWeek GCWA    
  on GCWA.ClaimID = CP.ClaimID     
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 
 Left Join DataIOIndividualPlan_232 IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
	left join DataIOSTDClaimCoverage_232 stdClaimCov
		on stdClaimCov.mapJobID = CP.mapJobID
			and stdClaimCov.ClaimID = CP.ClaimID


 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
and (
		(@ExcludeDivisionNumbers = 1
			and not exists (select *
							from #Divisions
							where ia.DivisionID = #Divisions.DivisionNumber)
		)
		or
		(@IncludeDivisionNumbers = 1
			and exists (select *
						from #Divisions
						where ia.DivisionID = #Divisions.DivisionNumber)
		)
	)
        

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                            
declare @RecordCount int

select @RecordCount = count(*)
from DataIOGeneric_232
where mapjobid = @intjobid
and mapRecordType = 'DT'



/******************************************************************                        
 Trailer Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Trailer Mapping'                        
                
Insert Into DataIOGeneric_232 (                        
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
 Field2
)

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'T',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode                
 'T1',     -- KeyField1                  
 'T1',     -- KeyField2                  
 'T1',     -- KeyField3                 
 'T',
 @RecordCount
    

drop table #DetailByWeek
drop table #SummaryByWeek
drop table #PolicyPEG
drop table #TmpEmpID
drop table #TmpEmpIDDetails
drop table #TmpPayData_Final
drop table #TmpPayData_Final_Components
Drop Table #TmpPayData_1
    
       
If @@ERROR != 0                        
 Begin                        
  Set @intError = 1                            
  Goto ERRORHANDLER                            
 End                        
                        
Return                        
                        
ErrorHandler:                        
 --Get the SP Name
 Select @varSPName = object_name(@@PROCID)
                        
 -- Store the Error Message in the var                        
 Select @varMessage =                         
  Case @intError                        
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'                        
   Else 'General Error at ' + Cast(@intError as varchar)                        
  End                        
                        
 --This will Raise the Error with the SP Name :: Error Message Set Above                        
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                        
                         
 /*************************************************************************                        
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                        
 *************************************************************************/                        
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                        
                         
                         
 RaisError(@varMessage, 16, 1)                        
                        
 Return                        
                        
End   
 
 go

 dba.stagetodbo
