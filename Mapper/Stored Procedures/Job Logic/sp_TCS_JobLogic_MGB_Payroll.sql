Create Procedure stage.sp_TCS_JobLogic_MGB_Payroll
(
@intClientID as int,
@intJobID as int,
@intSystemID as int,
@intJobRunLogID as int,
@intTestMode as int,
@intAuditMode as int,
@intTrackChanges as int
)
As
Begin

/******************************************************************
Purpose : This Proc will run job-specific logic

Inputs : ClientID
JobID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Séamus Cunningham 2020
History :
Notes :
*******************************************************************/

Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)

Declare @varStoredProc varchar(200)
Declare @varLogMsg varchar(500)
Declare @vcRegValue varchar(255)
Declare @RunDate datetime
Declare @key varchar(30)
Declare @intArchiveLoadLogID int
declare @WeeklyRun bit
declare @DivisionNumber varchar(255)




/*
Declare @intClientID int
Declare @intJobID int
Declare @intJobRunLogID int
Declare @intTestMode int
Declare @intAuditMode int
Declare @intTrackChanges int

Set @intClientID = 20015
SET @intJobID = 1766
SET @intJobRunLogID = -1
SET @intTestMode = 1
SET @intAuditMode = 0
SET @intTrackChanges = 0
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


/* *********************************************************************
Get ArchiveLoadLogID
********************************************************************* */
Set @varLogMsg = 'Get ArchiveLoadLogID: '

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'RestoreArchiveFromLoadLogID', @vcRegValue OUTPUT
Set @intArchiveLoadLogID = cast(@vcRegValue as int)

Set @varLogMsg = @varLogMsg + Convert (VarChar(20),@RunDate,101)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Declare @DebugMode as bit = 0
Declare @Debug_ClaimID as int		--	= 106424215
Declare @Debug_ClaimPaymentID int	--	= 68070091
Declare @WeekDaysOnly as bit = 0

/* *********************************************************************
Build #CalenderWeeks Table to store the Reporting periods for Each Week 
Note: Reporting period is Sunday – Saturday 
********************************************************************* */
declare @BeginExtractDate datetime
declare @EndExtractDate datetime    
declare @LastBASRunDate datetime    
declare @BasRunDate datetime

Select @BeginExtractDate = DATEADD(wk, DATEDIFF(wk, -1, @runDate), -8)  /* Sunday   */
Select @EndExtractDate = DATEADD(wk, DATEDIFF(wk, -1, @runDate), -2)	/* Saturday */

Select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@EndExtractDate)))
Select @LastBASRunDate = dateadd(dd,-7,@BasRunDate)

/* Reporting period Dates */ 
Select 1,'Begin Extract Date: '  + DATENAME ( WEEKDAY , @BeginExtractDate )  + ' - ' + Format(@BeginExtractDate, 'yyyy-MM-dd')  Union
Select 2,'End Extract Date: '  + DATENAME ( WEEKDAY , @EndExtractDate )  + ' - ' + Format(@EndExtractDate, 'yyyy-MM-dd')    Union
Select 3,'Bas Run Date: '  + DATENAME ( WEEKDAY , @BasRunDate )  + ' - ' + Format(@BasRunDate, 'yyyy-MM-dd hh:mm:ss') Union
Select 4,'Last BAS Run Date: '  + DATENAME ( WEEKDAY , @LastBASRunDate )  + ' - ' + Format(@LastBASRunDate, 'yyyy-MM-dd hh:mm:ss')  

/*******************************************************
Build Weekly pay-periods:  Weekly Begin & End dates
********************************************************/
declare @Index int = 1
declare @MaxInt int = 620
declare @IndexBeginDate datetime
declare @IndexEndDate datetime
declare @IndexLastBASRunDate datetime

create table #Dates
(
	DateID			int identity(1,1),
	BeginDate		datetime,
	EndDate			datetime,
	NumberOfDays	int
)

/*********************************************/
select @IndexBeginDate = dateadd(day,70,@BeginExtractDate)
select @IndexEndDate = dateadd(day,70,@EndExtractDate)
select @IndexLastBASRunDate = @LastBASRunDate
/*********************************************/

while (@Index <= @MaxInt)
begin

	insert into #Dates 
		select @IndexBeginDate, @IndexEndDate,	datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

	Set @IndexBeginDate			= dateadd(dd,-7,@IndexBeginDate)
	Set @IndexEndDate			= dateadd(dd,-7,@IndexEndDate)
	Set @IndexLastBASRunDate	= dateadd(dd,-7,@IndexLastBASRunDate)

	Set @Index = @Index + 1
end

/*******************************************************
Build A List of Calender Days, Each indivudil Day 
********************************************************/

declare @Index2 int = 1
declare @MaxInt2 int = @MaxInt * 7 
declare @IndexBeginDate2 datetime

select @IndexBeginDate2 =  dateadd(dd,70,@EndExtractDate) 

create table #CalenderDays
(
	DateID			int identity(1,1),
	Date			datetime,
	UnitDays		int
)
while (@Index2 <= @MaxInt2)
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

/*******************************************************
Get Data for Non-Pay Days 
*******************************************************/

Select Distinct
	CPD.mapJobID,
	CPD.ClaimID,
	CPD.ClaimPaymentID,
	CPD.ExtractDate,
	CPD.ComponentCode,
	D.BeginDate,
	D.EndDate,

	Sum
	(case when D.Date Between CPD.BeginDate and CPD.EndDate then 1
	Else 
		0 
	end) as NonPayDays,
	
	Max(isnull(NPP.TotalNonPayDays,0)) as TotalNonPayDays

into #TmpNonPayData
from DataIOClaimPaymentDetail CPD

	join #CalenderWeeks D on  D.Date Between CPD.BeginDate and CPD.EndDate

	INNER JOIN basComponentRefTable COMPRef                          
	ON CPD.ComponentCode = COMPRef.ComponentCode 
	And CPD.mapJobID = COMPRef.mapJobID     


	Left JOIN (
	Select Distinct mapJobID, ClaimID, ClaimPaymentID, ComponentCode, 
	Sum(isnull(
	Case when isnull(@WeekDaysOnly,0) = 0 then
		datediff(dd,BeginDate,EndDate) + 1 
		else 
	(
		 DATEDIFF(DAY, BeginDate, EndDate) + 1
		-(DATEDIFF(WEEK, BeginDate, EndDate) * 2)
		-CASE WHEN DATENAME(WEEKDAY, BeginDate) = 'Sunday' THEN 1 ELSE 0 END
		-CASE WHEN DATENAME(WEEKDAY, EndDate) = 'Saturday' THEN 1 ELSE 0 END
	)
	End ,0))  as TotalNonPayDays

	From DataIOClaimPaymentDetail where mapJobID = @intJobID
	and ComponentCode = 'NPP' 
	Group by mapJobID, ClaimID, ClaimPaymentID, ComponentCode
	) NPP
	ON CPD.mapJobID = NPP.mapJobID  	
		and CPD.ClaimID	= NPP.ClaimID	
		and CPD.ClaimPaymentID = NPP.ClaimPaymentID	
		and NPP.ComponentCode = 'NPP'

Where
	CPD.mapJobID = @intJobID   
	and isNull(CPD.ComponentCode,'') in ('NPP') 
	
Group by CPD.mapJobID, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ExtractDate, CPD.ComponentCode, D.BeginDate, D.EndDate
Order by CPD.ExtractDate DESC, CPD.ClaimPaymentID, D.BeginDate, CPD.ComponentCode


Set @varLogMsg = 'Get Data for Non-Pay Days'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*******************************************************
Get Data for Pay Days 
*******************************************************/

Select Distinct
	CPD.mapJobID,
	CPD.ClaimID,
	CPD.ClaimPaymentID,
	CPD.ExtractDate,
	CPD.ComponentCode,

	D.BeginDate,
	D.EndDate,

	Sum
	(case when D.Date Between CPD.BeginDate and CPD.EndDate then 1
	Else 
		0 
	end) as PayDays,
	
	Max(isnull(PP.TotalPayDays,0)) as TotalPayDays

into #TmpPayData
from DataIOClaimPaymentDetail CPD

	join #CalenderWeeks D on  D.Date Between CPD.BeginDate and CPD.EndDate

	INNER JOIN basComponentRefTable COMPRef                          
	ON CPD.ComponentCode = COMPRef.ComponentCode 
	And CPD.mapJobID = COMPRef.mapJobID     

	Left JOIN (
	Select Distinct mapJobID, ClaimID, ClaimPaymentID, ComponentCode, 
	Sum(isnull(
	Case when isnull(@WeekDaysOnly,0) = 0 then
		datediff(dd,BeginDate,EndDate) + 1 
		else 
	(
		 DATEDIFF(DAY, BeginDate, EndDate) + 1
		-(DATEDIFF(WEEK, BeginDate, EndDate) * 2)
		-CASE WHEN DATENAME(WEEKDAY, BeginDate) = 'Sunday' THEN 1 ELSE 0 END
		-CASE WHEN DATENAME(WEEKDAY, EndDate) = 'Saturday' THEN 1 ELSE 0 END
	)
	End ,0))  as TotalPayDays
	From DataIOClaimPaymentDetail 
		where mapJobID = @intJobID
		and ComponentCode  Not in ('EP','NPP', 'OVPR') 
	Group by mapJobID, ClaimID, ClaimPaymentID, ComponentCode
	) PP
	ON CPD.mapJobID = PP.mapJobID  	
		and CPD.ClaimID	= PP.ClaimID	
		and CPD.ClaimPaymentID = PP.ClaimPaymentID	
		and CPD.ComponentCode =  PP.ComponentCode

Where
	CPD.mapJobID = @intJobID   
	and isNull(CPD.ComponentCode,'') Not in ('EP','NPP', 'OVPR')
	
Group by CPD.mapJobID, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ExtractDate, CPD.ComponentCode, D.BeginDate, D.EndDate
Order by CPD.ExtractDate DESC, CPD.ClaimPaymentID, D.BeginDate, CPD.ComponentCode


Insert into #TmpPayData

Select Distinct
	CPD.mapJobID,
	CPD.ClaimID,
	CPD.ClaimPaymentID,
	CPD.ExtractDate,
	CPD.ComponentCode,

	D.BeginDate,
	D.EndDate,

	Sum
	(case when D.Date Between CP.PaymentPeriodBeginDate and CP.PaymentPeriodEndDate then 1
	Else 
		0 
	end) as PayDays,
	
	Max(isnull(PP.TotalPayDays,0)) as TotalPayDays

from DataIOClaimPaymentDetail CPD

	Inner Join DataIOClaimPayment CP                    
	On  CP.mapJobID = CPD.mapJobID
	And CP.ClaimID = CPD.ClaimID                    
	And CP.ClaimPaymentID = CPD.ClaimPaymentID 
	
	join #CalenderWeeks D on  D.Date Between CP.PaymentPeriodBeginDate and CP.PaymentPeriodEndDate

	INNER JOIN basComponentRefTable COMPRef                          
	ON CPD.ComponentCode = COMPRef.ComponentCode 
	And CPD.mapJobID = COMPRef.mapJobID     

	Left JOIN (
	Select Distinct CPD2.mapJobID, CPD2.ClaimID, CPD2.ClaimPaymentID, CPD2.ComponentCode, 
	Sum(isnull(
	Case when isnull(@WeekDaysOnly,0) = 0 then
		datediff(dd,CP2.PaymentPeriodBeginDate,CP2.PaymentPeriodEndDate) + 1 
		else 
	(
		 DATEDIFF(DAY, CP2.PaymentPeriodBeginDate, CP2.PaymentPeriodEndDate) + 1
		-(DATEDIFF(WEEK, CP2.PaymentPeriodBeginDate, CP2.PaymentPeriodEndDate) * 2)
		-CASE WHEN DATENAME(WEEKDAY, CP2.PaymentPeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END
		-CASE WHEN DATENAME(WEEKDAY, CP2.PaymentPeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END
	)
	End ,0))  as TotalPayDays
	From DataIOClaimPaymentDetail CPD2
		Inner Join DataIOClaimPayment CP2                    
		On  CP2.mapJobID = CPD2.mapJobID
		And CP2.ClaimID = CPD2.ClaimID                    
		And CP2.ClaimPaymentID = CPD2.ClaimPaymentID 

		where CPD2.mapJobID = @intJobID
		and CPD2.ComponentCode in ('OVPR') 
	Group by CPD2.mapJobID, CPD2.ClaimID, CPD2.ClaimPaymentID, CPD2.ComponentCode
	) PP
	ON CPD.mapJobID = PP.mapJobID  	
		and CPD.ClaimID	= PP.ClaimID	
		and CPD.ClaimPaymentID = PP.ClaimPaymentID	
		and CPD.ComponentCode =  PP.ComponentCode

Where
	CPD.mapJobID = @intJobID   
	and isNull(CPD.ComponentCode,'') in ('OVPR')
	
Group by CPD.mapJobID, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ExtractDate, CPD.ComponentCode, D.BeginDate, D.EndDate
Order by CPD.ExtractDate DESC, CPD.ClaimPaymentID, D.BeginDate, CPD.ComponentCode


Set @varLogMsg = 'Get Data for Pay Days'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***********************************************************
If there is a MIN and a PL
the Begin and End dates for the MIN should match the PL
************************************************************/

/* Match */
update T1
set 
	T1.PayDays	= T2.PayDays,
	T1.TotalPayDays = T2.TotalPayDays

From #TmpPayData T1
	Join #TmpPayData T2 	
		On T1.mapJobID			= T2.mapJobID
		And T1.ClaimID			= T2.ClaimID	
		And T1.ClaimPaymentID	= T2.ClaimPaymentID		
		And T1.ExtractDate		= T2.ExtractDate
		And T1.BeginDate		= T2.BeginDate
		and T2.ComponentCode	= 'PL'
Where 
	T1.ComponentCode = 'MIN'

/* Remove */
Delete T1
--Select Distinct T1.* 
From #TmpPayData T1
	Left Join #TmpPayData T2 	
		On T1.mapJobID			= T2.mapJobID
		And T1.ClaimID			= T2.ClaimID	
		And T1.ClaimPaymentID	= T2.ClaimPaymentID		
		And T1.ExtractDate		= T2.ExtractDate
		And T1.BeginDate		= T2.BeginDate
		and T2.ComponentCode	= 'PL'
	Join #TmpPayData T3
		On T1.mapJobID			= T3.mapJobID
		And T1.ClaimID			= T3.ClaimID	
		And T1.ClaimPaymentID	= T3.ClaimPaymentID		
		And T1.ExtractDate		= T3.ExtractDate
		and T3.ComponentCode	= 'PL'
Where 
	T1.ComponentCode = 'MIN'
	and T2.ComponentCode is null

/* Add */
insert into #TmpPayData 
Select Distinct  
	T1.mapJobID,
	T1.ClaimID,
	T1.ClaimPaymentID,
	T1.ExtractDate,
	T3.ComponentCode,
	T1.BeginDate,
	T1.EndDate,
	T1.PayDays,
	T1.TotalPayDays
From #TmpPayData T1
	Left Join #TmpPayData T2 	
		On T1.mapJobID			= T2.mapJobID
		And T1.ClaimID			= T2.ClaimID	
		And T1.ClaimPaymentID	= T2.ClaimPaymentID		
		And T1.ExtractDate		= T2.ExtractDate
		And T1.BeginDate		= T2.BeginDate
		and T2.ComponentCode	= 'MIN'
	Join #TmpPayData T3
		On T1.mapJobID			= T3.mapJobID
		And T1.ClaimID			= T3.ClaimID	
		And T1.ClaimPaymentID	= T3.ClaimPaymentID		
		And T1.ExtractDate		= T3.ExtractDate
		and T3.ComponentCode	= 'MIN'
Where 
	T1.ComponentCode = 'PL'
	and T2.ComponentCode is null


Set @varLogMsg = 'Update Data for MIN Pay Days'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/***********************************************************
If there is a EO and a PL
the Begin and End dates for the MIN should match the PL
************************************************************/

/* Match */
update T1
set 
	T1.PayDays	= T2.PayDays,
	T1.TotalPayDays = T2.TotalPayDays

From #TmpPayData T1
	Join #TmpPayData T2 	
		On T1.mapJobID			= T2.mapJobID
		And T1.ClaimID			= T2.ClaimID	
		And T1.ClaimPaymentID	= T2.ClaimPaymentID		
		And T1.ExtractDate		= T2.ExtractDate
		And T1.BeginDate		= T2.BeginDate
		and T2.ComponentCode	= 'PL'
Where 
	T1.ComponentCode = 'EO'

/* Remove */
Delete T1
--Select Distinct  T1.*
From #TmpPayData T1
	Left Join #TmpPayData T2 	
		On T1.mapJobID			= T2.mapJobID
		And T1.ClaimID			= T2.ClaimID	
		And T1.ClaimPaymentID	= T2.ClaimPaymentID		
		And T1.ExtractDate		= T2.ExtractDate
		And T1.BeginDate		= T2.BeginDate
		and T2.ComponentCode	= 'PL'
	Join #TmpPayData T3
		On T1.mapJobID			= T3.mapJobID
		And T1.ClaimID			= T3.ClaimID	
		And T1.ClaimPaymentID	= T3.ClaimPaymentID		
		And T1.ExtractDate		= T3.ExtractDate
		and T3.ComponentCode	= 'PL'
Where 
	T1.ComponentCode = 'EO'
	and T2.ComponentCode is null

/* Add */
insert into #TmpPayData 
Select Distinct  
	T1.mapJobID,
	T1.ClaimID,
	T1.ClaimPaymentID,
	T1.ExtractDate,
	T3.ComponentCode,
	T1.BeginDate,
	T1.EndDate,
	T1.PayDays,
	T1.TotalPayDays
From #TmpPayData T1
	Left Join #TmpPayData T2 	
		On T1.mapJobID			= T2.mapJobID
		And T1.ClaimID			= T2.ClaimID	
		And T1.ClaimPaymentID	= T2.ClaimPaymentID		
		And T1.ExtractDate		= T2.ExtractDate
		And T1.BeginDate		= T2.BeginDate
		and T2.ComponentCode	= 'EO'
	Join #TmpPayData T3
		On T1.mapJobID			= T3.mapJobID
		And T1.ClaimID			= T3.ClaimID	
		And T1.ClaimPaymentID	= T3.ClaimPaymentID		
		And T1.ExtractDate		= T3.ExtractDate
		and T3.ComponentCode	= 'EO'
Where 
	T1.ComponentCode = 'PL'
	and T2.ComponentCode is null

Set @varLogMsg = 'Update Data for EO Pay Days'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************
Get Data for Pay & Non-pay Weeks 
******************************************/

Select Distinct
	PP.mapJobID,
	PP.ClaimID,
	PP.ClaimPaymentID,
	PP.ExtractDate,
	PP.ComponentCode,
	PP.BeginDate,
	PP.EndDate,
	
	PP.PayDays,
		
	isnull(NPP_Days.NonPayDays,0) as NonPayDays,
	 
	PP.TotalPayDays,
	isnull(NPP_Total.TotalNonPayDays,0) as TotalNonPayDays

	,convert(decimal(15,2),0)as TotalAmount
	,convert(decimal(15,2),0) as WeeklyAmount
	,convert(decimal(15,2),0) as TotalWeeklyAmount
	,convert(decimal(15,2),0) as Rounding_Adjustment 

into #TmpPayDataFinal
From #TmpPayData PP

	Left Join (Select Distinct mapJobID, ClaimID,ClaimPaymentID,ExtractDate, TotalNonPayDays from #TmpNonPayData) NPP_Total 
	On 	PP.mapJobID				= NPP_Total.mapJobID
		And PP.ClaimID			= NPP_Total.ClaimID 
		And PP.ClaimPaymentID	= NPP_Total.ClaimPaymentID 
		And PP.ExtractDate		= NPP_Total.ExtractDate 

	Left Join #TmpNonPayData NPP_Days
	On 	PP.mapJobID				= NPP_Days.mapJobID
		And PP.ClaimID			= NPP_Days.ClaimID 
		And PP.ClaimPaymentID	= NPP_Days.ClaimPaymentID 
		And PP.ExtractDate		= NPP_Days.ExtractDate 
		And PP.BeginDate		= NPP_Days.BeginDate 
		And PP.EndDate			= NPP_Days.EndDate 


Set @varLogMsg = 'Get Data for Pay & Non-pay Weeks'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
/***********************************************************
Do not apply the NPP to ComponentCode 'PER'
************************************************************/
update T1
set 
	T1.NonPayDays	= 0,
	T1.TotalNonPayDays = 0

From #TmpPayDataFinal T1
Where 
	T1.ComponentCode = 'PER'
	and T1.TotalNonPayDays > 0

Set @varLogMsg = 'Uppdate Data for NPP on ComponentCode PER.'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***********************
update Amount fields 
************************/

Select CPD.MapJobId,  CPD.ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode, CPD.ExtractDate, Sum(isnull(CPD.ComponentAmount,0.00)) TotalComponentAmount
into #TotalAmounts
From DataIOClaimPaymentDetail CPD
Where  CPD.mapJobID = @intJobID
	and isNull(CPD.ComponentCode,'') Not in ('EP','NPP') 
Group by CPD.MapJobId, CPD.ClaimID, CPD.ClaimPaymentID, CPD.ComponentCode, CPD.ExtractDate


update PDF
set 
	PDF.TotalAmount = T.TotalComponentAmount, 
	PDF.WeeklyAmount = 
	Case when (TotalPayDays - TotalNonPayDays) <> 0 Then 
		Convert(decimal(15,2), (isnull(T.TotalComponentAmount,0.00)							/(TotalPayDays - TotalNonPayDays)) * (PayDays - NonPayDays))
	Else 0.00 End 

from #TmpPayDataFinal PDF
	Join #TotalAmounts T
		On  T.mapJobID = @intJobID
		and PDF.ClaimID = T.ClaimID 
		and PDF.ClaimPaymentID = T.ClaimPaymentID
		and PDF.ComponentCode = T.ComponentCode
		and PDF.ExtractDate = T.ExtractDate


Set @varLogMsg = 'update Amount fields'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************************************************************************
If there is a penny left over on the weekly breakdown - Drop it and add it back in the Rounding_Adjustment
******************************************************************************************************************************/

Select mapJobID, ClaimID,	ClaimPaymentID, Min(ComponentCode) as ComponentCode, ExtractDate, BeginDate, Sum(WeeklyAmount) as TotalWeeklyAmount  
into #TotalWeeklyAmount from #TmpPayDataFinal
Group by  mapJobID, ClaimID,	ClaimPaymentID, ExtractDate, BeginDate 


update PDF
set 
	PDF.TotalWeeklyAmount = T.TotalWeeklyAmount
from #TmpPayDataFinal PDF
	Join #TotalWeeklyAmount T
		On  T.mapJobID = @intJobID
		and PDF.ClaimID = T.ClaimID 
		and PDF.ClaimPaymentID = T.ClaimPaymentID
		and PDF.ExtractDate = T.ExtractDate
		and PDF.BeginDate =  T.BeginDate

update PDF
set 		
	PDF.Rounding_Adjustment = 
 	Case when T.TotalWeeklyAmount = 0.01 or T.TotalWeeklyAmount = -0.01 Then T.TotalWeeklyAmount * -1 		
	Else 0.00 End 
from #TmpPayDataFinal PDF
	Join #TotalWeeklyAmount T
		On  T.mapJobID = @intJobID
		and PDF.ClaimID = T.ClaimID 
		and PDF.ClaimPaymentID = T.ClaimPaymentID
		and PDF.ComponentCode = T.ComponentCode
		and PDF.ExtractDate = T.ExtractDate
		and PDF.BeginDate =  T.BeginDate

Drop table #TotalWeeklyAmount

Set @varLogMsg = 'Rounding_Adjustment'
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--/******************************************
--Get Rounding_Adjustment amounts  
--******************************************/
--update PDF
--set PDF.Rounding_Adjustment =  PDF.TotalAmount - T.Total_WeeklyAmounts

--From #TmpPayDataFinal PDF
--join (
--	select ClaimID,	ClaimPaymentID, ComponentCode, ExtractDate, Sum(WeeklyAmount) as Total_WeeklyAmounts  
--	from #TmpPayDataFinal Group by ClaimID,	ClaimPaymentID, ExtractDate, ComponentCode) T 
--	On T.ClaimID = PDF.ClaimID
--	and  T.ClaimPaymentID = PDF.ClaimPaymentID
--	and  T.ComponentCode = PDF.ComponentCode
--	and  T.ExtractDate = PDF.ExtractDate

--/******************************************
--only apply Rounding_Adjustment to FirstBeginDate  
--******************************************/
--update PDF1 
--	set PDF1.Rounding_Adjustment = 0.00 
--From #TmpPayDataFinal PDF1
--	Left Join ( 
--	Select PDF2.ClaimID, PDF2.ClaimPaymentID, PDF2.ComponentCode, PDF2.ExtractDate,  Min(PDF2.BeginDate)  as FirstBeginDate
--	From #TmpPayDataFinal PDF2
--	Where PDF2.WeeklyAmount <> 0   
--	Group by PDF2.ClaimID, PDF2.ClaimPaymentID, PDF2.ComponentCode, PDF2.ExtractDate ) PDF3 
--	On	PDF3.ClaimID			= PDF1.ClaimID	
--	AND	PDF3.ClaimPaymentID		= PDF1.ClaimPaymentID	
--	AND	PDF3.ComponentCode		= PDF1.ComponentCode	
--	AND	PDF3.ExtractDate		= PDF1.ExtractDate	
--	AND	PDF3.FirstBeginDate		= PDF1.BeginDate	
--where PDF3.ClaimID is null 


--Set @varLogMsg = 'Rounding_Adjustment'
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************
Error Checking  
******************************************/
Declare @Maxdays as int  

Select @Maxdays = CAse when @WeekDaysOnly = 1 then 5 else 7 end 

set @varMessage = 'Value for PayDays or NonPayDays is greater that the max alowed per week. Check calculations table!'
if exists(Select ClaimID, ClaimPaymentID from #TmpPayDataFinal where PayDays > @Maxdays or NonPayDays > @Maxdays)
	RaisError(@varMessage, 16, 1) 

set @varMessage = 'TotalNonPayDays greater than TotalPayDays. Check calculations table!'
if exists(Select ClaimID, ClaimPaymentID from #TmpPayDataFinal where TotalPayDays - TotalNonPayDays <= 0 and TotalAmount > 0)
	RaisError(@varMessage, 16, 1) 

set @varMessage = 'Rounding_Adjustment outside of range. Check calculations table!'
if exists(Select ClaimID, ClaimPaymentID from #TmpPayDataFinal where  Rounding_Adjustment > 0.5 or  Rounding_Adjustment < -0.5)
	RaisError(@varMessage, 16, 1) 

set @varMessage = ''

/*******************************************************
Clean up temp tables 
********************************************************/
Drop table #Dates
Drop table #CalenderDays
Drop table #TotalAmounts
Drop table #CalenderWeeks
Drop table #TmpNonPayData
Drop table #TmpPayData

/******************************************************************                        
  Get EE Information from TCS Data                        
*******************************************************************/ 
Select 
		mapJobID
		,ltrim(rtrim(ICI.EmployeeID)) as EmployeeID 
		,ICI.SubscriberID
		,ICI.ClaimID	  
into #ICI 
From DATAIOInsuredClaimInfo ICI
Where mapJobID = @intJobID

select Distinct 

	R8.TaxpayerIdentifier							as EmployeeTaxpayerID, 
	ltrim(rtrim(R8.EmployeeIdentifier))				as EmployeeID,
	rtrim(R8.WorkStateCode)							as WorkStateProvince,
	Cast(R8.WorkedHoursQuantity as Float) /100.00	as WorkWeekScheduledHourQuantity,
	rtrim(R8.DepartmentCode)						as BUSINESS_UNIT,
	Cast(R8.WorkedHoursQuantity as Float) /100.00	as TCS_WorkWeekScheduledHourQuantity,
	WWH.WeeklyWorkHours								as BAS_WeeklyWorkHours,

	Case 
		when isnull(WWH.WeeklyWorkHours,0.00) = 0.00 
			Then Cast(R8.WorkedHoursQuantity as Float) /100.00 
		else WWH.WeeklyWorkHours end				as WeeklyWorkHours

	,ICI.SubscriberID
	,ICI.ClaimID
	,R8.PayRate										as HourlyRate
	,R8.WageRate									as HourlyRate_Test

into #TmpEmpID
	From dwMapRecord8 R8

	Left Join #ICI ICI
		on ICI.mapJobID = R8.mapJobID
		and ICI.EmployeeID = LTrim(RTrim(R8.EmployeeIdentifier))
	
	Left Join DataIOClaim CL
		On  CL.mapJobID = ICI.mapJobID
		And CL.SubscriberID = ICI.SubscriberID
		and CL.ClaimID = ICI.ClaimID 

	Left Join basWeeklyWorkHours WWH 
		On CL.ClaimID = WWH.ClaimID
		and CL.mapJobID	= WWH.mapJobID

	Where R8.mapJobID = @intJobID

Drop table #ICI


Set @varLogMsg = 'Get EE Information from TCS Data  '
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                        
•	Production Policy Numbers: 
		New SISTD 00955959; 
		New MA ASO PML 00955960 
			excluding PEGs 004  & 006 monthly employees and PEG 005 terminated employees, 
		
		existing SISTD 00136563 and 00676713 (Wentworth Douglass NH)                       
*******************************************************************/
Select Distinct IA.MapJobId, IA.ClaimID, IA.PolicyID, IP.EligibilityGroupLabelCode as PEG
into #PolicyPEG
From DataIOIndividualAgreement IA 
Left Join DataIOIndividualPlan IP          
	On IP.mapJobID = IA.mapJobID          
	And IP.ClaimID = IA.ClaimID
Where IA.MapJobID = @intJobID
/* Production Policy Numbers */
and 
(
IA.PolicyID in ('00955959', '00955960', '00136563', '00676713' )
and not ( IA.PolicyID = '00955960' and IP.EligibilityGroupLabelCode in ('004','005','006'))
)
--or 
--(
--/* TEST Policy Numbers */
--PolicyID in ('00431029', '00431030')
--and not ( PolicyID = '00431030' and PayGroupID in ('004','005','006'))
--)

/******************************************************************
Job Data Set1 - Payment Rows
*******************************************************************/
Select

C.ClaimID,

IA.PolicyID,
IA.DivisionID,
IA.PayGroupID,
CPD.ExtractDate,

CPD.ClaimPaymentID,
CPD.ComponentCode,
CPD.BeginDate,
CPD.EndDate,

Case When Len(ICI.EmployeeID) = 14 then  ltrim(rtrim(ICI.EmployeeID))
Else EID.EmployeeID End as EmployeeID,

Case
When Len(ltrim(rtrim(ICI.EmployeeID))) = 14 then
	Left(ltrim(Right(ltrim(rtrim(ICI.EmployeeID)) ,10)),9)
Else
	Left(ltrim(Right(EID.EmployeeID,10)),9)
End as EMPLID,

Case
When Len(ltrim(rtrim(ICI.EmployeeID)) ) = 14 then
	Right(ltrim(rtrim(ICI.EmployeeID)),1)
Else
	Case When Len(EID.EmployeeID) = 14 Then
		Right(ltrim(rtrim(ICI.EmployeeID)),1)
	Else
		''
	End
End as EMPL_RCD,

rtrim(Me.NameFirst) as First_Name,
rtrim(Me.NameLast) as Last_Name,

Null									as EARNINGS_END_DT,

/* This will represent a sequence of pay rows per employee per claim with the lowest number of 1 representing the row with the most recent reporting end date */
Null as SEQ_NO,

'' as HOURS,

CPD.WeeklyAmount + CPD.Rounding_Adjustment  as DOLLARS,
CPD.WeeklyAmount + CPD.Rounding_Adjustment as GOAL_AMOUNT,

EID.BUSINESS_UNIT, 

'' as DEPTID,
'' as JOBCODE,
'' as PHYSICIAN_NUMBER,
'' as GL_PAY_TYPE,

'TXB' as ERNCD,

Format(DATEADD(wk, DATEDIFF(wk, -1, CPD.enddate), 5),'dd-MM-yyyy') as Week_Ending,

/* Scheduled Hours will pull from FML DATA */
isnull(EID.WorkWeekScheduledHourQuantity, isnull(EID.BAS_WeeklyWorkHours,0)) as Standard_hours,

STD.PlanEarningsAmount,
FORMAT(
Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
	isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00))
	else 0.00 End, 'N5') as hourly_rate,

convert(decimal(15,5),
Case When IA.PolicyID In ('00431030', '00955960') and isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
	((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
	else 0.00 End
) as MA_State_Hours_Paid,

convert(decimal(15,5),
Case When IA.PolicyID in ('00431029', '00955959', '00136563','00676713') and isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
	((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
	else 0.00 End
) as STD_hours_paid

	, Format(CLI.LastWorkDate,'dd-MMM-yyyy')			as Last_Date_Worked
	, Format(CLI.DisabilityBeginDate,'dd-MMM-yyyy')	as Date_of_Disability

	--, CS.ClaimStatusEventCode						as Paid_Leave_Status

	,Case
	when M.CLI_CurrentStatus = 'Open' Then 'OP'
	when M.CLI_CurrentStatus = 'Closed' Then 'CL'
	Else '' End										as Paid_Leave_Status

	,M.CLI_StatusReason								as Paid_Leave_Status_Reason
	, Format(CPS.PaymentStatusRecordCreateTimestamp,'dd-MMM-yyyy')		as Paid_Status_Reason_Date

	/*
	24.	MA State Plan offset amount use the BAS component of PL and work state of MA,
	if the offset is PL an the employee has a different work state for their full EEID (ABC 1234567891)
	the this will show in the Non-MA State plan offset amount, format will reflect the appropriate -/+ sign and will be 0.00
	*/
	,Case
		When CPD.ComponentCode = 'PL'  and EID.WorkStateProvince = 'MA' Then
		CPD.WeeklyAmount + CPD.Rounding_Adjustment
		Else 0.00
		End as 'MA_State_plan_offset_amount'

	/*
	25.	MA State Plan Hours will reflect the number of hours that the dollar amount in the MA State Plan Offset Amount field represents.
		This will not show a sign -/+, format is 00.0000, see rule #9 for rules to calculate hours values.
	*/
	,
	convert(decimal(15,5),
	Case
		When CPD.ComponentCode = 'PL'  and EID.WorkStateProvince = 'MA' Then

			Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
			((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
			else 0.00 End
		Else '0.00'End
	) as MA_state_plan_hours

	,Case
		When CPD.ComponentCode in ('SD','PL')   and EID.WorkStateProvince != 'MA' Then
		CPD.WeeklyAmount + CPD.Rounding_Adjustment
		Else 0.00
		End as NON_MA_State_plan_offset_amount

	,
	convert(decimal(15,5),
	Case
		When CPD.ComponentCode in ('SD','PL')   and EID.WorkStateProvince != 'MA' Then

			Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
			((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
			else 0.00 End
		Else '0.00'End
	) as NON_MA_State_hours_for_offset

	, EID.WorkStateProvince  as Work_State

	,Case
		When CPD.ComponentCode = 'OVPR' Then
		CPD.WeeklyAmount + CPD.Rounding_Adjustment
		Else 0.00
		End as Overpayment_Reduction_Amount

	,
	convert(decimal(15,5),
	Case
		When CPD.ComponentCode = 'OVPR' Then
			Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
			((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
			else 0.00 End
		Else '0.00'End
	) as Overpayment_Reduction_Hours


	,Case
		When CPD.ComponentCode In ('WCP','WCT','ESTWC') Then
		CPD.WeeklyAmount + CPD.Rounding_Adjustment
		Else 0.00
		End as WC

	,
	convert(decimal(15,5),
	Case
		When CPD.ComponentCode In ('WCP','WCT','ESTWC')  Then
			Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
			((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
			else 0.00 End
		Else '0.00'End
	) as WC_hours


		,Case
		When CPD.ComponentCode In ('SLLV') and CLI.PrimaryDiagnosisCode = 'U07.1' Then
		CPD.WeeklyAmount + CPD.Rounding_Adjustment
		Else 0.00
		End as Covid_Offset

		,
		convert(decimal(15,5),
		Case
		When CPD.ComponentCode In ('SLLV') and CLI.PrimaryDiagnosisCode = 'U07.1' Then
			Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
			((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
			else 0.00 End
		Else '0.00'End
		) as Covid_Hours

		,Case When  isnull(COMPRef.ComponentCategoryCode,'') != 'BEN' then
			Case When not (CPD.ComponentCode In ('SLLV') and CLI.PrimaryDiagnosisCode = 'U07.1') Then
				Case When CPD.ComponentCode Not In ('WCP','WCT','ESTWC', 'OVPR', 'PL', 'SD' )  Then
				CPD.WeeklyAmount + CPD.Rounding_Adjustment
				Else 0.00 End
			Else 0.00 End
		Else 0.00
		End as All_Other_Offsets

		,
		convert(decimal(15,5),
		Case When isnull(COMPRef.ComponentCategoryCode,'') != 'BEN' then
			Case When not (CPD.ComponentCode In ('SLLV') and CLI.PrimaryDiagnosisCode = 'U07.1') Then
				Case When CPD.ComponentCode Not In ('WCP','WCT','ESTWC', 'OVPR', 'PL', 'SD' )  Then
					Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
					((CPD.WeeklyAmount + CPD.Rounding_Adjustment) / isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)))
					Else 0.00 End
				Else 0.00 End
			Else 0.00 End
		Else 0.00 End
		) as All_Other_Offset_Hours

	, CLI.OccupationRelatedCode as  Work_Related

	/*
	38.	Transition claim indicator – This will be populated with a Y for the following rules below, otherwise the field will be blank
	If the claim is in Policy#00136563
	If the claim is in Policy#00676713 and the date of disability is prior to 1/1/2021
	If the claim is in Policy 00955960 and is in Pay Group 003 or 004
	*/

	,Case
		When IA.PolicyID = '00136563' Then 'Y'
	Else
		Case When IA.PolicyID = '00676713' and CLI.DisabilityBeginDate < '2021-01-01'Then 'Y'
		Else
			Case 
				When IA.PolicyID in ('00955960')  and IA.PayGroupID In ('006')Then 'Y'
				When IA.PolicyID in ('00955960')  and IA.PayGroupID In ('005')Then 'F'
			Else
				''
			End
			--Case When IA.PolicyID in ('00955960','00431030')  and IA.PayGroupID In ('003', '004')Then 'Y'
			--Else
			--	''
			--End
		End
	End as Transition_Claim_Indicator


	, '' as Intermittent_Indicator

	/*
	40.	McLean Monthly Employee Indicator - This will be a Y if the employee is in Policy 00955959 PEG 007 or policy 00955960 PEG 003,
	for any other policy PEG combination the field will be blank (NOTE: these employees are showing as weekly pay on the file)
	*/
	,Case
		When IA.PolicyID in ('00955959','00431029') and PG.PEG In ('007') Then 'Y'
	Else
		Case When IA.PolicyID in ('00955960','00431030')  and PG.PEG In ('003') Then 'Y'
		Else
			''
		End
	End as McLean_Monthly_Employee_Indicator


	,Case When Len(ICI.EmployeeID) = 14 then
		Left(ltrim(rtrim(ICI.EmployeeID)),3)
	Else
		Left(ltrim(rtrim(EID.EmployeeID)),3)
	End as Company_Code

--	,C.ClaimID


,CASE when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
	then CP.ClaimPaymentAmount * -1.00
 Else
	CP.ClaimPaymentAmount
 END as PaymentAmount

,Case 
	When Cast(CP.PaymentPeriodBeginDate as Date) >=  Cast(CPD.BeginDate as Date) then CP.PaymentPeriodBeginDate 
	Else CPD.BeginDate End As PaymentPeriodBeginDate


,Case 
	When Cast(CP.PaymentPeriodEndDate as Date) <=  Cast(CPD.EndDate as Date) then CP.PaymentPeriodEndDate 
	Else CPD.enddate End As PaymentPeriodEndDate


 ,isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) as HourlyRate

 , C.ClaimID				as Event_ClaimID
 , 'Payment Row'			as Event_ClaimStatus

into #Tmp_CL_Data
From DataIOClaim C

  	Left Join DataIOSTDClaimCoverage STD
	On	C.ClaimId = STD.ClaimId
	And	C.mapJobId = STD.mapJobID

  Inner Join DataIOClaimPayment CP
   On  CP.mapJobID = C.mapJobID
   And CP.ClaimID = C.ClaimID
   And CP.SubscriberID = C.SubscriberID

  Inner Join DataIOClaimStatus CS
	On	C.SubscriberID = CS.SubscriberID
	and	C.ClaimID = CS.ClaimID
	and	C.mapJobID = CS.mapJobID
	and	C.mapDirectionFlag = CS.mapDirectionFlag
	And CS.BeginRowDate <= @BasRunDate And CS.EndRowDate >= @BasRunDate  

  Inner Join DataIOIndividualAgreement IA
   On C.SubscriberID = IA.SubscriberID
   And C.ClaimID = IA.ClaimID
   And C.mapJobID = IA.mapJobID

	Inner Join #PolicyPEG PG
	On PG.MapJobId = C.MapJobId
	And PG.ClaimID = C.ClaimID

  Inner Join DataIOMember ME
   On CP.SubscriberID = ME.SubscriberID
   And CP.mapJobID = ME.mapJobID

 Inner Join DataIOClaimantInfo CLI
   On CLI.SubscriberID = C.SubscriberID
   And CLI.ClaimID = C.ClaimID
   And CLI.mapJobID = C.mapJobID

 Inner Join DataIOInsuredClaimInfo ICI
   On C.ClaimID = ICI.ClaimID
   And C.mapJobID = ICI.mapJobID

 INNER JOIN #TmpPayDataFinal CPD
   ON
   --CP.SubscriberID = CPD.SubscriberID
   CP.ClaimID = CPD.ClaimID
   And CP.ClaimPaymentID = CPD.ClaimPaymentID
   And CP.mapJobID = CPD.mapJobID

 INNER JOIN basComponentRefTable COMPRef
	ON CPD.ComponentCode = COMPRef.ComponentCode
	And CPD.mapJobID = COMPRef .mapJobID

 Inner Join DataIOClaimPaymentStatus CPS
	ON CP.ClaimID = CPS.ClaimID
	And CP.ClaimPaymentID = CPS.ClaimPaymentID
	And CP.mapJobID = CPS.mapJobID
	and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')

 Left JOIN car_CLI_BASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode

 Left Join #tmpEmpID EID
	on  C.SubscriberID = EID.SubscriberID
	and C.ClaimID = EID.ClaimID

Where

	C.mapJobID = @intJobID
	And CP.ExtractDate > @LastBASRunDate
	AND CP.ExtractDate <= @BasRunDate
	AND isNull(CPD.ComponentCode,'') != 'EP'

	/* Do Not Report Tax */
	and isNull(COMPRef.FinancialCategoryCode,'') != 'TAX'
	and COMPRef.ComponentTypeCode != 'IRL'

	/* Only Repot Payment Rows when Archive is not set to -1 (First Job Run) */
	and @intArchiveLoadLogID <> -1

Order by EID.EmployeeID


Set @varLogMsg = 'Get Job Data Set1 - Payment rows' + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************
Job Data Set2 - Status Rows 
*******************************************************************/

Select

	C.ClaimID,

	IA.PolicyID,
	IA.DivisionID,
	IA.PayGroupID,
	null as ExtractDate,		--  CPD.ExtractDate,

	null as ClaimPaymentID,		-- CPD.ClaimPaymentID,
	null as ComponentCode,		-- CPD.ComponentCode,
	null as BeginDate,			-- CPD.BeginDate,
	@EndExtractDate as EndDate,			-- CPD.EndDate,

	Case When Len(ICI.EmployeeID) = 14 then  ltrim(rtrim(ICI.EmployeeID))
	Else EID.EmployeeID End as EmployeeID,

	Case
	When Len(ltrim(rtrim(ICI.EmployeeID))) = 14 then
	Left(ltrim(Right(ltrim(rtrim(ICI.EmployeeID)) ,10)),9)
	Else
	Left(ltrim(Right(EID.EmployeeID,10)),9)
	End as EMPLID,

	Case
	When Len(ltrim(rtrim(ICI.EmployeeID)) ) = 14 then
	Right(ltrim(rtrim(ICI.EmployeeID)),1)
	Else
	Case When Len(EID.EmployeeID) = 14 Then
		Right(ltrim(rtrim(ICI.EmployeeID)),1)
	Else
		''
	End
	End as EMPL_RCD,

	rtrim(Me.NameFirst) as First_Name,
	rtrim(Me.NameLast) as Last_Name,

	Null as EARNINGS_END_DT,

	/* This will represent a sequence of pay rows per employee per claim with the lowest number of 1 representing the row with the most recent reporting end date */
	Null as SEQ_NO,

	'' as HOURS,

	0 as DOLLARS,
	0 as GOAL_AMOUNT,

	EID.BUSINESS_UNIT, 

	'' as DEPTID,
	'' as JOBCODE,
	'' as PHYSICIAN_NUMBER,
	'' as GL_PAY_TYPE,

	'TXB' as ERNCD,

	Format(@EndExtractDate,'dd-MM-yyyy') as Week_Ending,

	/* Scheduled Hours will pull from FML DATA */
	isnull(EID.WorkWeekScheduledHourQuantity, isnull(EID.BAS_WeeklyWorkHours,0)) as Standard_hours,

	STD.PlanEarningsAmount,
	FORMAT(
	Case When isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) > 0  then
	isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00))
	else 0.00 End, 'N5') as hourly_rate,

	0 as MA_State_Hours_Paid,
	0 as STD_hours_paid

	, Format(CLI.LastWorkDate,'dd-MMM-yyyy')		as Last_Date_Worked
	, Format(CLI.DisabilityBeginDate,'dd-MMM-yyyy')	as Date_of_Disability

	,Case
	when M.CLI_CurrentStatus = 'Open' Then 'OP'
	when M.CLI_CurrentStatus = 'Closed' Then 'CL'
	Else '' End										as Paid_Leave_Status

	,M.CLI_StatusReason								as Paid_Leave_Status_Reason
	,Null  as Paid_Status_Reason_Date

	,0.00 as MA_State_plan_offset_amount
	,0.0000 as MA_state_plan_hours

	,0.00 as NON_MA_State_plan_offset_amount
	,0.0000 as NON_MA_State_hours_for_offset

	, EID.WorkStateProvince  as Work_State

	,0.00 as Overpayment_Reduction_Amount
	,0.0000 as Overpayment_Reduction_Hours
	
	,0.00 as WC
	,0.0000 as WC_hours

	,0.00 as Covid_Offset
	,0.0000 as Covid_Hours

	
	,0.00 as All_Other_Offsets
	,0.00 as All_Other_Offset_Hours

	, CLI.OccupationRelatedCode as  Work_Related

	,Case
		When IA.PolicyID = '00136563' Then 'Y'
	Else
		Case When IA.PolicyID = '00676713' and CLI.DisabilityBeginDate < '2021-01-01'Then 'Y'
		Else
			Case 
				When IA.PolicyID in ('00955960')  and IA.PayGroupID In ('006')Then 'Y'
				When IA.PolicyID in ('00955960')  and IA.PayGroupID In ('005')Then 'F'
			Else
				''
			End
			--Case When IA.PolicyID in ('00955960','00431030')  and IA.PayGroupID In ('003', '004')Then 'Y'
			--Else
			--	''
			--End
		End
	End as Transition_Claim_Indicator

	, '' as Intermittent_Indicator

	,Case
		When IA.PolicyID in ('00955959','00431029') and PG.PEG In ('007') Then 'Y'
	Else
		Case When IA.PolicyID in ('00955960','00431030')  and PG.PEG In ('003') Then 'Y'
		Else
			''
		End
	End as McLean_Monthly_Employee_Indicator
	

	,Case When Len(ICI.EmployeeID) = 14 then
		Left(ltrim(rtrim(ICI.EmployeeID)),3)
	Else
		Left(ltrim(rtrim(EID.EmployeeID)),3)
	End as Company_Code

	, 0 as PaymentAmount
	,Null As PaymentPeriodBeginDate
	,Null As PaymentPeriodEndDate

	,isnull(EID.HourlyRate,isnull(EID.HourlyRate_Test,0.00)) as HourlyRate

	, C.ClaimID					as Event_ClaimID
	,	Case
			when  PayData.Event_ClaimID is null then 'Status Row' 
			Else 'Status Row - With Payment Row' 
		End   as Event_ClaimStatus

	,ME.SubscriberID

into #Tmp_Status_Data
From DataIOClaim C

  	Left Join DataIOSTDClaimCoverage STD
	On	C.ClaimId = STD.ClaimId
	And	C.mapJobId = STD.mapJobID

  Inner Join DataIOClaimStatus CS
	On	C.SubscriberID = CS.SubscriberID
	and	C.ClaimID = CS.ClaimID
	and	C.mapJobID = CS.mapJobID
	and	C.mapDirectionFlag = CS.mapDirectionFlag
	And CS.BeginRowDate <= @BasRunDate And CS.EndRowDate >= @BasRunDate  

  Inner Join DataIOIndividualAgreement IA
   On C.SubscriberID = IA.SubscriberID
   And C.ClaimID = IA.ClaimID
   And C.mapJobID = IA.mapJobID

	Inner Join #PolicyPEG PG
	On PG.MapJobId = C.MapJobId
	And PG.ClaimID = C.ClaimID
	

  Inner Join DataIOMember ME
   On C.SubscriberID = ME.SubscriberID
   And C.mapJobID = ME.mapJobID

 Inner Join DataIOClaimantInfo CLI
   On CLI.SubscriberID = C.SubscriberID
   And CLI.ClaimID = C.ClaimID
   And CLI.mapJobID = C.mapJobID

 Inner Join DataIOInsuredClaimInfo ICI
   On C.ClaimID = ICI.ClaimID
   And C.mapJobID = ICI.mapJobID

 Left JOIN car_CLI_BASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode

  Left Join #tmpEmpID EID
	on  C.SubscriberID = EID.SubscriberID
	and C.ClaimID = EID.ClaimID

  Left Join (Select Distinct Event_ClaimID From #Tmp_CL_Data) PayData
		On PayData.Event_ClaimID = C.ClaimID

Where

	C.mapJobID = @intJobID
	
	/* Last day worked is 30 days or less than the run date of the report */
	and CLI.LastWorkDate <= Dateadd(day, 30,Cast(@runDate as Date))

	/* Only Repot Closed Status Rows when Archive set to -1 (First Job Run) */
	and ((@intArchiveLoadLogID = -1 and M.CLI_CurrentStatus = 'Closed') or @intArchiveLoadLogID > -1)

	/*Only report status when EEID is set in BAS */
	and Len(ltrim(rtrim(ICI.EmployeeID))) >= 14


Order by EID.EmployeeID

Set @varLogMsg = 'Get Job Data Set2 - Status rows' + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************
Detail Mapping - Detail
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - Detail'

Insert Into DataIOGenericFMLA (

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
,Field19
,Field20
,Field21
,Field22
,Field23
,Field24
,Field25
,Field26
,Field27
,Field28
,Field29
,Field30
,Field31
,Field32
,Field33
,Field34
,Field35
,Field36
,Field37
,Field38
,Field39
,Field40
,Field41
,Field42
,Field43
,Field44
,Field45
,Field46
,Field47

,EventClaimID
,EventClaimStatus
)


/******************************************
Final Output 
******************************************/
Select 
 
	@intJobID,              -- mapJobID                      
	@intJobRunLogID,            -- mapJobRunLogID          
	0,                -- mapDirectionFlag                      
	@intSystemID,             -- mapSystemID                      
	@intClientID,             -- mapClientID                                 
	'PR',               -- mapRecordType   (SR: Status Row, PR: Pay Row, SP: Status With Pay Row)                                   
	NULL,               -- mapActionCode                      
	NULL,               -- mapErrorCode                
	
	T.ClaimID	as Keyfield1,																		-- KeyField1 
	EMPLID		as Keyfield2,																		-- KeyField2  	
	Format(EndDate,'dd-MMM-yyyy') as Keyfield3,														-- KeyField3  

	EMPLID,
	EMPL_RCD,
	First_Name,
	Last_Name,
	'' as EARNINGS_END_DT,

	--ROW_NUMBER() OVER(PARTITION BY T.ClaimID, ClaimPaymentID ORDER BY EndDate DESC) AS Rownumber,
	ROW_NUMBER() OVER(PARTITION BY T.ClaimID ORDER BY EndDate DESC) AS Rownumber,

	isNull(HOURS,'') as HOURS,
	Sum(DOLLARS) as DOLLARS,
	Sum(GOAL_AMOUNT) as GOAL_AMOUNT,
	BUSINESS_UNIT,	

	DEPTID,	
	JOBCODE,	
	PHYSICIAN_NUMBER,	
	GL_PAY_TYPE,	
	isNull(ERNCD,'') as ERNCD,
	Format(EndDate,'dd-MMM-yyyy') as Report_wk_EndDate,
	Standard_hours,
	Replace(Format(Sum(MA_State_Hours_Paid),'N4'),'-','')  as MA_State_Hours_Paid,
	Replace(Format(Sum(STD_hours_paid),'N4'),'-','')  as STD_hours_paid,
	Last_Date_Worked,

	Date_of_Disability,
	Paid_Leave_Status,
	Paid_Leave_Status_Reason,
	Paid_Status_Reason_Date,
	Sum(MA_State_plan_offset_amount) as MA_State_plan_offset_amount,	
	Replace(Format(Sum(MA_state_plan_hours),'N4'),'-','')  as MA_state_plan_hours,
	Sum(NON_MA_State_plan_offset_amount) as NON_MA_State_plan_offset_amount,
	Replace(Format(Sum(NON_MA_State_hours_for_offset),'N4'),'-','')  as NON_MA_State_hours_for_offset,
	Work_State,
	Sum(Overpayment_Reduction_Amount) as Overpayment_Reduction_Amount,	

	Replace(Format(Sum(Overpayment_Reduction_Hours),'N4'),'-','')  as Overpayment_Reduction_Hours,
	Sum(WC) as WC,	
	Replace(Format(Sum(WC_hours),'N4'),'-','')  as WC_hours,
	Sum(Covid_Offset) as Covid_Offset,	
	Replace(Format(Sum(Covid_Hours),'N4'),'-','')  as Covid_Hours,
	Sum(All_Other_Offsets) as All_Other_Offsets,	
	Replace(Format(Sum(All_Other_Offset_Hours),'N4'),'-','')  as All_Other_Offset_Hours,
	Work_Related,	
	Transition_Claim_Indicator,
	Intermittent_Indicator,	

	McLean_Monthly_Employee_Indicator,	
	Company_Code,
	T.ClaimID,

	Format(Min(T.PaymentPeriodBeginDate),'dd-MMM-yyyy') as PaymentPeriodBeginDate,
	Format(Max(T.PaymentPeriodEndDate),'dd-MMM-yyyy') as PaymentPeriodEndDate,

	HourlyRate,
	PolicyID
	--ClaimPaymentID,
	--WeeklyWorkHours, 
	--ExtractDate

	,Event_ClaimID
	,Event_ClaimStatus

from #Tmp_CL_Data T

	Left Join basWeeklyWorkHours WWH On
	--mapJobID	
	T.ClaimID = WWH.ClaimID


-- Where PolicyID in ('00431029', '00431030')
-- Where ExtractDate = '2020-12-22 00:00:00.000'

Group by	

	EMPLID,
	EMPL_RCD, 
	First_Name, 
	Last_Name, 
	HOURS, 
	BUSINESS_UNIT,	
	DEPTID,
	JOBCODE,	
	PHYSICIAN_NUMBER,	
	GL_PAY_TYPE,	
	ERNCD,
	Standard_hours,
	EndDate,
	Last_Date_Worked,
	Date_of_Disability,
	Paid_Leave_Status,
	Paid_Leave_Status_Reason,
	Paid_Status_Reason_Date, 
	Work_State,
	Work_Related,	
	Transition_Claim_Indicator,
	Intermittent_Indicator,	
	McLean_Monthly_Employee_Indicator,	
	Company_Code,
	T.ClaimID
	--,ClaimPaymentID
	--,T.PaymentPeriodBeginDate
	--,T.PaymentPeriodEndDate
	,T.HourlyRate
	,PolicyID
	-- ,WeeklyWorkHours
	-- , ExtractDate

	,Event_ClaimID
	,Event_ClaimStatus

-- Order by EMPLID, ClaimID, Rownumber

Union 

Select 
 
	@intJobID,              -- mapJobID                      
	@intJobRunLogID,            -- mapJobRunLogID          
	0,                -- mapDirectionFlag                      
	@intSystemID,             -- mapSystemID                      
	@intClientID,             -- mapClientID                                 
	'SR',        
	/* mapRecordType   (SR: Status Row, PR: Pay Row, SP: Status With Pay Row)  */

	NULL,               -- mapActionCode                      
	NULL,               -- mapErrorCode                
	
	T.ClaimID	 as Keyfield1,																			-- KeyField1 
	isnull(EMPLID,SubscriberID)		 as Keyfield2,														-- KeyField2  	
	'Status Row' as Keyfield3,																			-- KeyField3  

	EMPLID,
	EMPL_RCD,
	First_Name,
	Last_Name,
	'' as EARNINGS_END_DT,
	ROW_NUMBER() OVER(PARTITION BY T.ClaimID, ClaimPaymentID ORDER BY EndDate DESC) AS Rownumber,
	isNull(HOURS,'') as HOURS,
	Sum(DOLLARS) as DOLLARS,
	Sum(GOAL_AMOUNT) as GOAL_AMOUNT,
	BUSINESS_UNIT,	

	DEPTID,	
	JOBCODE,	
	PHYSICIAN_NUMBER,	
	GL_PAY_TYPE,	
	isNull(ERNCD,'') as ERNCD,
	Format(EndDate,'dd-MMM-yyyy') as Report_wk_EndDate,
	Standard_hours,
	Replace(Format(Sum(MA_State_Hours_Paid),'N4'),'-','')  as MA_State_Hours_Paid,
	Replace(Format(Sum(STD_hours_paid),'N4'),'-','')  as STD_hours_paid,
	Last_Date_Worked,

	Date_of_Disability,
	Paid_Leave_Status,
	Paid_Leave_Status_Reason,
	'' as Paid_Status_Reason_Date,
	Sum(MA_State_plan_offset_amount) as MA_State_plan_offset_amount,	
	Replace(Format(Sum(MA_state_plan_hours),'N4'),'-','')  as MA_state_plan_hours,
	Sum(NON_MA_State_plan_offset_amount) as NON_MA_State_plan_offset_amount,
	Replace(Format(Sum(NON_MA_State_hours_for_offset),'N4'),'-','')  as NON_MA_State_hours_for_offset,
	Work_State,
	Sum(Overpayment_Reduction_Amount) as Overpayment_Reduction_Amount,	

	Replace(Format(Sum(Overpayment_Reduction_Hours),'N4'),'-','') as Overpayment_Reduction_Hours,
	Sum(WC) as WC,	
	Replace(Format(Sum(WC_hours),'N4'),'-','')  as WC_hours,
	Sum(Covid_Offset) as Covid_Offset,	
	Replace(Format(Sum(Covid_Hours),'N4'),'-','')  as Covid_Hours,
	Sum(All_Other_Offsets) as All_Other_Offsets,	
	Replace(Format(Sum(All_Other_Offset_Hours),'N4'),'-','')  as All_Other_Offset_Hours,
	Work_Related,	
	Transition_Claim_Indicator,
	Intermittent_Indicator,	

	McLean_Monthly_Employee_Indicator,	
	Company_Code,
	T.ClaimID,

	'' as PaymentPeriodBeginDate,
	'' as PaymentPeriodEndDate,
	HourlyRate,
	PolicyID
	--ClaimPaymentID,
	--WeeklyWorkHours, 
	--ExtractDate
	,Event_ClaimID
	,Event_ClaimStatus

from #Tmp_Status_Data T

	Left Join basWeeklyWorkHours WWH On
	--mapJobID	
	T.ClaimID = WWH.ClaimID


-- Where PolicyID in ('00431029', '00431030')
-- Where ExtractDate = '2020-12-22 00:00:00.000'

Group by	

	SubscriberID,
	EMPLID,
	EMPL_RCD, 
	First_Name, 
	Last_Name, 
	HOURS, 
	BUSINESS_UNIT,	
	DEPTID,
	JOBCODE,	
	PHYSICIAN_NUMBER,	
	GL_PAY_TYPE,	
	ERNCD,
	Standard_hours,
	EndDate,
	Last_Date_Worked,
	Date_of_Disability,
	Paid_Leave_Status,
	Paid_Leave_Status_Reason,
	Paid_Status_Reason_Date, 
	Work_State,
	Work_Related,	
	Transition_Claim_Indicator,
	Intermittent_Indicator,	
	McLean_Monthly_Employee_Indicator,	
	Company_Code,
	T.ClaimID
	,ClaimPaymentID
	,T.PaymentPeriodBeginDate
	,T.PaymentPeriodEndDate
	,T.HourlyRate
	,PolicyID
	-- ,WeeklyWorkHours
	-- , ExtractDate
	,Event_ClaimID
	,Event_ClaimStatus

Order by EMPLID, ClaimID, Rownumber

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*******************************************************
Clean up temp tables 
********************************************************/
Drop table #PolicyPEG
Drop table #TmpEmpID
Drop table #TmpPayDataFinal
Drop table #Tmp_CL_Data
Drop table #Tmp_Status_Data

/*************************************************************************
*************************************************************************/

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
go
