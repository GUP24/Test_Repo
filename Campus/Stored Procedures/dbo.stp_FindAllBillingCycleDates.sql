If exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllBillingCycleDates]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllBillingCycleDates]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_FindAllBillingCycleDates 
(
	@iEmployersID int,
	@iBillingCycleID int
)

AS

SET NOCOUNT ON

/********************************************************************************
FOR:		stp_FindAllBillingCycleProducts
CAMPUS VERSION: 
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
****************************************************************************/

Declare @CycleFrequency int, @NbOfWeek_Month int, @DateDays int, @WeekDay int, @Firstday smalldatetime, @WeekNbDays int,
	@Month int, @Day int

Select Distinct Top 1 @CycleFrequency = CycleFrequency, @NbOfWeek_Month = NbOfWeek_Month, @DateDays = DateDays from EmployersBillingCycle
where BillingCycleID = @iBillingCycleID and EmployersID = @iEmployersID

Create table #BillCycle (Cycledate Smalldatetime)

If @CycleFrequency = 0 -- Daily
	Begin
	Insert into #BillCycle Select dateadd(day,-1,getdate())
	Insert into #BillCycle Select dateadd(day,-2,getdate())
	Insert into #BillCycle Select dateadd(day,-3,getdate())
	Insert into #BillCycle Select dateadd(day,-4,getdate())
	Insert into #BillCycle Select dateadd(day,-5,getdate())
	Insert into #BillCycle Select dateadd(day,-6,getdate())
	End

If @CycleFrequency = 1 -- Weekly
	Begin
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'Monday'
		Begin
		Set @WeekDay = 1
		End
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'TuesDay'
		Begin
		Set @WeekDay = 2
		End
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'WednesDay'
		Begin
		Set @WeekDay = 3
		End
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'Thursday'
		Begin
		Set @WeekDay = 4
		End
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'Friday'
		Begin
		Set @WeekDay = 5
		End
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'Saturday'
		Begin
		Set @WeekDay = 6
		End
	If DATENAME(weekday, dateadd(day,-1,getdate())) = 'Sunday'
		Begin
		Set @WeekDay = 7
		End

	if @WeekDay > @DateDays
		Begin
		Set @Firstday = dateAdd(day, (-1-(@WeekDay - @DateDays)),getdate())
		End
	Else if @WeekDay < @DateDays
		Begin
		Set @Firstday = dateAdd(day, (-1-@WeekDay),getdate())
		End
	Else if @WeekDay = @DateDays
		Begin
		Set @Firstday = dateAdd(day, -1,getdate())
		End
	Set @WeekNbDays = (@NbOfWeek_Month * 7)
	Insert into #BillCycle Select @Firstday
	Insert into #BillCycle Select dateadd(day,-@WeekNbDays ,@Firstday)
	Set @WeekNbDays = @WeekNbDays + (@NbOfWeek_Month * 7)
	Insert into #BillCycle Select dateadd(day,-@WeekNbDays ,@Firstday)
	Set @WeekNbDays = @WeekNbDays + (@NbOfWeek_Month * 7)
	Insert into #BillCycle Select dateadd(day,-@WeekNbDays ,@Firstday)
	Set @WeekNbDays = @WeekNbDays + (@NbOfWeek_Month * 7)
	Insert into #BillCycle Select dateadd(day,-@WeekNbDays ,@Firstday)
	Set @WeekNbDays = @WeekNbDays + (@NbOfWeek_Month * 7)
	Insert into #BillCycle Select dateadd(day,-@WeekNbDays ,@Firstday)
	End

If @CycleFrequency = 2 -- Monthly
	Begin
	Set @Month = month(getdate())
	Set @Day = day(dateadd(day,-1,getdate()))

	If @Month = 12
		begin
		Set @Firstday = dateadd(day,-1,convert(smalldatetime, ('1/1/' + str(year(getdate())+1))))
		end
	Else
		begin
		Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(@Month + 1) + '/1/' + str(year(getdate())))))
		end

	If @DateDays = 31 
		Begin
		if (datediff(day, getdate(), @Firstday) >= 0)
			Begin
			Set @Firstday = dateadd(month, -1, @Firstday)
			Set @Firstday = dateadd(day, -1, dbo.LastMonthDay(@Firstday))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - @NbOfWeek_Month , @Firstday)
			Set @Firstday = dateadd(day, -1, dbo.LastMonthDay(@Firstday))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - @NbOfWeek_Month , @Firstday)
			Set @Firstday = dateadd(day, -1, dbo.LastMonthDay(@Firstday))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - @NbOfWeek_Month , @Firstday)
			Set @Firstday = dateadd(day, -1, dbo.LastMonthDay(@Firstday))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - @NbOfWeek_Month , @Firstday)
			Set @Firstday = dateadd(day, -1, dbo.LastMonthDay(@Firstday))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - @NbOfWeek_Month , @Firstday)
			Set @Firstday = dateadd(day, -1, dbo.LastMonthDay(@Firstday))
			Insert into #BillCycle Select @Firstday
			End
		End
	Else If @DateDays = 1
		Begin
		if datediff(day, getdate(), @Firstday) >= 0
			Begin
			Set @Firstday = dateadd(day, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1)  , @Firstday)
			Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			End
		End
	Else
		Begin
		if datediff(day, getdate(), @Firstday) >= 0
			Begin
			Set @Firstday = dateadd(day, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday)))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1)  , @Firstday)
			Set @Firstday = dateadd(day,-1,dateadd(month, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday))))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,dateadd(month, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday))))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,dateadd(month, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday))))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,dateadd(month, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday))))))
			Insert into #BillCycle Select @Firstday
			Set @Firstday = dateadd(month, - (@NbOfWeek_Month - 1), @Firstday)
			Set @Firstday = dateadd(day,-1,dateadd(month, -1, convert(smalldatetime, (str(month(@Firstday)) + '/'+ str(@dateDays) + '/' + str(year(@Firstday))))))
			Insert into #BillCycle Select @Firstday
			End
		End
	End
	
Select * from #BillCycle
Drop Table #BillCycle


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO