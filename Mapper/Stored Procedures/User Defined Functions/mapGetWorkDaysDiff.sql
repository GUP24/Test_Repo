
Create Function [stage].[mapGetWorkDaysDiff] (@BeginDate DateTime, @EndDate DateTime)  

/******************************************************************
Purpose :   This Proc will return a Business Date based on the option provided. 
			

Inputs  :   @BeginDate
			@EndDate
		
Returns :   @NumDays

Authors	:	Sean Macklin		24-May-2012 

History:	

Notes:		
*******************************************************************/

Returns int

Begin
	/*
	Declare @BeginDate DateTime
	Declare @EndDate DateTime

	Set	@BeginDate = GetDate()
	Set	@EndDate = GetDate()
	*/

	Declare @NumDays Int
	Select	@BeginDate =	Case
								When DateName (weekday,@BeginDate) = 'Saturday' Then dateadd (Day,-1,@BeginDate)
								When DateName (weekday,@BeginDate) = 'Sunday' Then dateadd (Day,-2,@BeginDate)
								Else @BeginDate
							End,
			@EndDate =		Case
								When DateName (weekday,@EndDate) = 'Saturday' Then dateadd (Day,-1,@EndDate)
								When DateName (weekday,@EndDate) = 'Sunday' Then dateadd (Day,-2,@EndDate)
								Else @EndDate
							End

	Select @NumDays = DateDiff(dd, @BeginDate, @EndDate) - DateDiff(ww, @BeginDate, @EndDate)*2 + 1

	Return @NumDays
End

go
dba.stagetodbo
go
