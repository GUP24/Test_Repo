
Create Function [stage].[mapDaysInMonth] (@day Int, @yr Int, @mon Int)

/******************************************************************
Purpose :   This Proc will return the number of the specified day number
			in a calander month.
			

Inputs  :   @day
			@yr
			@mon
			
Returns :   @NumDays

Authors	:	Sean Macklin		13-June-2013

History:	

Notes:		
*******************************************************************/

Returns int
As Begin

Declare @start_date DateTime,
		@end_date DateTime,
		@days Int,
		@wd Int
		
Set @start_date = Cast (@yr As VarChar(4)) + Right ('0' + Cast (@mon As VarChar(2)), 2) + '01'
Set @end_date = DateAdd(Month, 1, @start_date)
Set @days = DateDiff(Day, @start_date, @end_date)
Set @wd = DatePart(WeekDay, @start_date)

Return (Select (@days - ((@day - @wd + 7) % 7) - 1) / 7 + 1)

End

go
dba.stagetodbo
go
