if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_GetBillingCycleStartDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetBillingCycleStartDate]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


Create Procedure stp_GetBillingCycleStartDate
	@CycleID int,
	@EmployersID int,
	@BillingCycleDate smalldatetime,
	@PreBillingCycleDate smalldatetime Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/13/2003
	Created By		: yogesh
	Description		: this procedure returns the previous BillingCycleDate

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

/** BillingCycle Variables **/
Declare @CycleFrequency int, @NbOfWeek_Month int, @DateDays int, @WeekDay int, @Firstday smalldatetime
Declare @WeekNbDays int,@Month int, @Day int

BEGIN
	
Select Distinct Top 1 @CycleFrequency = CycleFrequency, @NbOfWeek_Month = NbOfWeek_Month, 
	@DateDays = DateDays from EmployersBillingCycle
	where BillingCycleID = @CycleID and EmployersID = @EmployersID

If @CycleFrequency = 0 -- Daily
	Begin
		Set @PreBillingCycleDate =  dateadd(day,-1,@BillingCycleDate)
	End
If @CycleFrequency = 1 -- Weekly
	Begin
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'Monday'
			Begin
				Set @WeekDay = 1
			End
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'TuesDay'
			Begin
				Set @WeekDay = 2
			End
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'WednesDay'
			Begin
				Set @WeekDay = 3
			End
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'Thursday'
			Begin
				Set @WeekDay = 4
			End
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'Friday'
			Begin
				Set @WeekDay = 5
			End
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'Saturday'
			Begin
				Set @WeekDay = 6
			End
		If DATENAME(weekday, dateadd(day,-1,@BillingCycleDate)) = 'Sunday'
			Begin
				Set @WeekDay = 7
			End

		if @WeekDay > @DateDays
			Begin
				Set @PreBillingCycleDate = dateAdd(day, (-1-(@WeekDay - @DateDays)),@BillingCycleDate)
			End
		Else if @WeekDay < @DateDays
			Begin
				Set @PreBillingCycleDate = dateAdd(day, (-1-@WeekDay),@BillingCycleDate)
			End
		Else if @WeekDay = @DateDays
			Begin
				Set @PreBillingCycleDate = dateAdd(day, -1,@BillingCycleDate)
			End
	End
If @CycleFrequency = 2 -- Monthly
	Begin
		Set @Month = month(@BillingCycleDate)
		Set @Day = day(dateadd(day,-1,@BillingCycleDate))
		If @DateDays = 31
			Begin
				Set @Firstday = dateadd(day,-2,convert(smalldatetime, (str(@Month) + '/1/' + str(year(@BillingCycleDate)))))
				if (datediff(day, @BillingCycleDate, @Firstday) >= 0)
					Begin
						Set @PreBillingCycleDate = dateadd(day, -2, convert(smalldatetime, (str(month(@Firstday)) + '/1/' + str(year(@Firstday)))))
					End	
				else
					Set @PreBillingCycleDate = @Firstday

			End
		Else
			Begin
				Set @Firstday = dateadd(day,-1,convert(smalldatetime, (str(@Month) + '/' + str(@DateDays) + '/' + str(year(@BillingCycleDate)))))
				if datediff(day, @BillingCycleDate, @Firstday) >= 0
					Begin
						Set @PreBillingCycleDate = dateadd(month, -1, @Firstday)

					End
				else 
					Set @PreBillingCycleDate = @Firstday
			End
	end
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
