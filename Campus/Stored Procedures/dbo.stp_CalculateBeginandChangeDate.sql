
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE procedure stage.stp_CalculateBeginandChangeDate
(
 @eeWaitingRulesID int, @HireDate smalldatetime, @EffDate smalldatetime output
)

as
--=============== Verified for Campus 4.5 -- Logic OK -- PK =====================

/********************************************************************************
FOR:		CalculateBeginandChangeDate
CAMPUS VERSION: 4.5
DATE CREATED:	[10/19/2000]
AUTHOR: 	[Pradeep Kumar]
DESCRIPTION	Will Calculate Effective date and Termination Date based on Waiting rule and
		Event date (As Hire Date Parameter).
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
02/20/01	pkumar		--
06/05/02	sdarisipudi	Procedure Encrypted
01/27/03	Pradeep		Add Logic for New waiting rule with eeTimingID 
				8,9,10,11 
04/25/03	Pradeep		Add a logic to include Event date in the calculation.
08/07/03    kbeke    Add logic for new waiting rule with eeTimingID 12 (ttweb 4782)
06/14/2004	yogesh	added logic for new waiting rule with timingid =13, removed the WITH ENCRYPTION clause from the stored procedure
11/12/2007	Subhash		Added new logic for eeTimingsID 16(TD 7824)
06/12/2009	Subhash		Modified eeTimingsID 16 logic to expand additional waiting rules
********************************************************************************/

declare @NbofDays int
declare @NbofMonths int
declare @TimingsID int
declare @TotalNoofDays int
declare @vMonth int
declare @CalculatedDate smalldatetime
declare @EvaluationID int
declare @AsOfMonth int
declare @AsOfDay int
declare @WaitDay int
declare @vDay int
declare @vqarter int

Select @NbofDays = Nbofdays, @NbofMonths = NbofMonths, @TimingsID = eeTimingsID, @EvaluationID = eeEvaluationID, 
@AsOfMonth = AsOfMonth, @AsOfDay = AsOfDay from eeWaitingRules where eeWaitingRulesID = @eeWaitingRulesID

if @TimingsID = 11 
	Begin
	Set @CalculatedDate = Getdate()
	End
else
	Begin
	Set @CalculatedDate = @HireDate
	End
if @NbofDays > 0 
	Begin
	set @TotalNoofDays = @NbofDays -1 -- Event date is day one
	Set @CalculatedDate = dateadd(day,@TotalNoofDays,@CalculatedDate)
	End
if @Nbofmonths > 0
	Begin
	Set @CalculatedDate = dateadd(month,@Nbofmonths,@CalculatedDate)
	End
if @timingsid = 11
	Begin
	if @NbofDays = 0 and @Nbofmonths = 0 
		Begin
		Set @timingsid = 1
		End
	Else
		Begin
		Set @timingsid = 3
		End
	End
if @timingsid = 9
	Begin
	if datepart(dd,@CalculatedDate) = 1
		Begin
		Set @timingsid = 1
		End
	Else
		Begin
		Set @timingsid = 2
		End
	End
if @timingsid = 8
	Begin
	Set @WaitDay = datepart(dd,@CalculatedDate)
	if @WaitDay >= 1 and @WaitDay < 16
		Begin
		Set @timingsid = 2
		End
	Else
		Begin
		Set @CalculatedDate = dateadd(month,1,@CalculatedDate)
		Set @timingsid = 2
		End
	End	

if @timingsid = 16
	Begin
		Set @WaitDay = datepart(dd,@CalculatedDate)
		if @WaitDay >= 1 and @WaitDay < 16
			select @EffDate = convert(smalldatetime, str(datepart(mm, @CalculatedDate)) + '/' + str(@AsOfDay) + '/' + 
				str(datepart(yyyy, @CalculatedDate)),101)
		Else
			Set @timingsid = 5
	End	

if @timingsid = 17
	Begin
		Set @WaitDay = datepart(dd,@CalculatedDate)

		if @WaitDay >= 1 and @WaitDay < 4
			SET @EffDate = DATEADD(mm, DATEDIFF(mm,0,@CalculatedDate) + 2, 0)
		Else
			SET @EffDate = DATEADD(mm, DATEDIFF(mm,0,@CalculatedDate) + 3, 0)
	End	

--Select 'Calculated Date', @CalculatedDate
if @timingsid  =  1 
  	select  @EffDate = @CalculatedDate
if @timingsid  =  2 
  	begin
   		select @vMonth = datepart(mm, @CalculatedDate)
		-- Increase the year by one when @vmonth is 12
   		if @vmonth = 12
			Begin
    				select @vmonth = 1
				select @EffDate = dateadd(yy,1,convert(smalldatetime, str(@vmonth) 
				+ '/1/' + str(datepart(yyyy, @CalculatedDate)),101))   
			End
		else
    			Begin 
				select @vmonth = @vmonth + 1
	   			select @EffDate = convert(smalldatetime, str(@vmonth) + '/1/' + 
				str(datepart(yyyy, @CalculatedDate)),101)
  			End
	end
if @timingsid = 3
 	select @EffDate = convert(smalldatetime, str(datepart(mm, @CalculatedDate)) + '/1/' + 
		str(datepart(yyyy, @CalculatedDate)),101)
if @timingsid = 4
  	begin
   		select @vmonth = datepart(mm, @CalculatedDate)
   		if @vmonth = 12 
			Begin
    				select @vmonth = 2
   				select @EffDate = DateAdd(yy,1,dateAdd(dd, -1, convert(smalldatetime, str(@vmonth) + 
				'/1/' + str(datepart(yyyy, @CalculatedDate)),101)))
			end
   		else if @vmonth = 11
			Begin
    				select @vmonth = 1
   				select @EffDate = dateAdd(dd, -1, dateadd(yy,1,convert(smalldatetime, str(@vmonth) + 
				'/1/' + str(datepart(yyyy, @CalculatedDate)),101)))
			End
   		else
			Begin
    				select @vmonth = @vmonth + 2
	   			select @EffDate = dateAdd(dd, -1, convert(smalldatetime, str(@vmonth) + '/1/' + 
				str(datepart(yyyy, @CalculatedDate)),101))
			End
  	end
if @timingsid = 5
  	begin
   		select @vmonth = datepart(mm, @CalculatedDate)
   		if @vmonth = 12
			Begin
	    			select @vmonth = 1
   				select @EffDate = dateAdd(dd, -1, dateadd(yy,1,convert(smalldatetime, str(@vmonth) 
				+ '/1/' + str(datepart(yyyy, @CalculatedDate)),101)))
			End
   		else
			Begin
    				select @vmonth = @vmonth + 1
   				select @EffDate = dateAdd(dd,-1,convert(smalldatetime, str(@vmonth) + '/1/' + 
				str(datepart(yyyy, @CalculatedDate)),101))
			End
  	end
if @timingsid = 6
	begin
		Select @vmonth = datepart(mm, @CalculatedDate)
		Select @EffDate = case @vmonth
			When 1 then convert(smalldatetime, '4/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 2 then convert(smalldatetime, '4/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 3 then convert(smalldatetime, '4/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 4 then convert(smalldatetime, '7/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 5 then convert(smalldatetime, '7/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 6 then convert(smalldatetime, '7/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 7 then convert(smalldatetime, '10/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 8 then convert(smalldatetime, '10/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 9 then convert(smalldatetime, '10/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 10 then convert(smalldatetime, '1/1/' + str(datepart(yyyy, @CalculatedDate)+1)) 
			When 11 then convert(smalldatetime, '1/1/' + str(datepart(yyyy, @CalculatedDate)+1)) 
			When 12 then convert(smalldatetime, '1/1/' + str(datepart(yyyy, @CalculatedDate)+1)) 
		End
	End
if @timingsid = 7
	begin
		Select @vmonth = datepart(mm, @CalculatedDate)
		Select @EffDate = case @vmonth
			When 1 then convert(smalldatetime, '2/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 2 then convert(smalldatetime, '4/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 3 then convert(smalldatetime, '4/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 4 then convert(smalldatetime, '6/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 5 then convert(smalldatetime, '6/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 6 then convert(smalldatetime, '8/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 7 then convert(smalldatetime, '8/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 8 then convert(smalldatetime, '10/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 9 then convert(smalldatetime, '10/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 10 then convert(smalldatetime, '12/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 11 then convert(smalldatetime, '12/1/' + str(datepart(yyyy, @CalculatedDate))) 
			When 12 then convert(smalldatetime, '2/1/' + str(datepart(yyyy, @CalculatedDate)+1)) 
		End
	End
if @timingsid = 10
	Begin
	if @EvaluationID = 1
		Begin
		Set @EffDate = convert(smalldatetime, str(@AsOfMonth) + '/' + str(@AsOfDay) + '/' + str(datepart(yyyy, @CalculatedDate)))
		end
	else if @EvaluationID = 2
		Begin
		Set @EffDate = convert(smalldatetime, str(@AsOfMonth) + '/' + str(@AsOfDay) + '/' + str(datepart(yyyy, @CalculatedDate)+1))
		end
	End

if @timingsid = 12
    begin
        set @EffDate = dateadd(day, -1, @CalculatedDate)
    end

if @timingsid = 13 -- New Waiting Rule for termination
	begin
		if datepart(day,@CalculatedDate) != 1
			begin
				if datepart(month,@CalculatedDate) < 12
					set @EffDate =  dateadd(day,-1,''+ltrim(datepart(month,dateadd(month,1,@CalculatedDate)))+'/1/'+ltrim(datepart(year,@CalculatedDate))+'')
				Else
					set @EffDate =  dateadd(day,-1,'1/1/'+ltrim(datepart(year,dateadd(year,1,@CalculatedDate)))+'')

			end
		else
			set @EffDate =  dateadd(day,-1,@CalculatedDate)
	end 
if @timingsid  =  14 
  	begin
		select @vDay = datepart(day, @CalculatedDate)
   		select @vMonth = datepart(mm, @CalculatedDate)
		if @vDay = 1
			select @vmonth = @vmonth + 1
		else
			select @vmonth = @vmonth + 2
--select '@vDay', @vDay, '--@vmonth', @vmonth
		-- Increase the year by one when @vmonth is > 12 & Month
   		if @vmonth = 13
			Begin
				select @EffDate = convert(smalldatetime, '1/1/'+ str(datepart(yyyy, @CalculatedDate)+1),101)
			End
   		else if @vmonth = 14
			Begin
				select @EffDate = convert(smalldatetime, '2/1/'+ str(datepart(yyyy, @CalculatedDate)+1),101)
			End
		else 
    			Begin 
	   			select @EffDate = convert(smalldatetime, str(@vmonth) + '/1/' + str(datepart(yyyy, @CalculatedDate)),101)
  			End
	end
if @timingsid = 15
	begin
		select @vqarter = datepart(qq,@CalculatedDate)
		if @vqarter = 1
			select @EffDate = convert(smalldatetime, '3/31/'+ str(datepart(yyyy, @CalculatedDate)),101)
		else if @vqarter = 2
			select @EffDate = convert(smalldatetime, '6/30/'+ str(datepart(yyyy, @CalculatedDate)),101)
		else if @vqarter = 3
			select @EffDate = convert(smalldatetime, '9/30/'+ str(datepart(yyyy, @CalculatedDate)),101)
		else if @vqarter = 4
			select @EffDate = convert(smalldatetime, '12/31/'+ str(datepart(yyyy, @CalculatedDate)),101)

	end

return 

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO




