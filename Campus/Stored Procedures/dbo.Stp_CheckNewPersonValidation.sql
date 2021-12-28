
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Person profile (New Employee Addition)
CAMPUS VERSION: 4.5
DATE CREATED:	07/23/2001
AUTHOR: 	Tamara
USED AT		Used to validated data input on Add employee screen of campus
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
1/09/2003	Pradeep			Add encryption Logic
2/6/2008	Subhash			Changes included for Future New Hires for Rel: JSLv2008.1
08/08/08	Subhash			EmployeeID Added for Campus 8.9 Release; Unique per Employer; Olympics started today in China :)
********************************************************************************/

CREATE PROCEDURE STAGE.Stp_CheckNewPersonValidation
        @SSN char(11), 
        @eePersonStatusID int, 
        @HireDate  smalldatetime,
        @DateOfBirth smalldatetime,
        @DeathDate smalldatetime,
        @TerminationDate smalldatetime,
        @RetirementDate smalldatetime,
        @LeaveofAbsenceDate smalldatetime,
        @ReturnLOADate smalldatetime,
        @LTDDate smalldatetime,
        @LTDReturnDate smalldatetime,
        @LocationChangeDate smalldatetime,
        @AddressChangeDate smalldatetime,
        @LastTerminationDate smalldatetime,
        @ClassDate smalldatetime,
		@EmployersID int,
		@EmployeeID varchar(50),
        @ValidMessage varchar(255) Output,
        @ReturnCode int OutPut


As

set  TEXTSIZE 2000
set @ReturnCode = 0
Declare @FutureEventsFlag int, @NbOfDaysInFuture int, @ShowNewDate tinyint

Select @FutureEventsFlag = FutureEventsFlag
From Employers 
Where EmployersID = @EmployersID

If (@FutureEventsFlag > 0)
	exec stp_S_GetEventFutureDays @EmployersID, 34, @NbOfDaysInFuture output

If exists(Select * from Persons where SSN = @SSN and EmployersID = @EmployersID)
	BEGIN
		set @ReturnCode = 1
        		GoTo ReturnMessage         
	END

If (@HireDate is null)
	BEGIN
		set @ReturnCode = 86
		GoTo ReturnMessage
	END
Else If (@FutureEventsFlag > 0 and Datediff(day, getdate(), @HireDate) > 0)
	BEGIN
		If @eePersonStatusID != 14
			BEGIN
				set @ReturnCode = 138
					GoTo ReturnMessage
			END
	END

If (@DateOfBirth is null)
	BEGIN
		set @ReturnCode = 2
		GoTo ReturnMessage
	END
Else
	BEGIN
		If (DateDiff(dd, @HireDate,  @DateOfBirth ) >= 0) 
			BEGIN
				set @ReturnCode = 3
        	       		GoTo ReturnMessage
			END
		If (DateDiff(dd, @DateOfBirth, getDate() )<= 0) 
			BEGIN
				set @ReturnCode = 88
        	       		GoTo ReturnMessage
			END
	END

If (@EmployeeID is not NULL)
	BEGIN
		If (Select count(*) from Persons Where EmployersID = @EmployersID and EmployeeID = @EmployeeID) > 0
			BEGIN
				set @ReturnCode = 139
					GoTo ReturnMessage
			END
	END

--Active		
if @eePersonStatusID = 14
	BEGIN
		If (@FutureEventsFlag > 0)
			BEGIN
				If DateDiff(day, getdate(), @HireDate) > @NbOfDaysInFuture
					BEGIN
						set @ReturnCode = 134
						set @ShowNewDate = 1
							GoTo ReturnMessage
					END
			END
		Else If  (DateDiff(day, @HireDate, getDate() ) < 0)
			BEGIN
				set @ReturnCode = 130
                		GoTo ReturnMessage
			END
		If  @TerminationDate is not null
			BEGIN
				If (@FutureEventsFlag > 0)
					BEGIN
						If (Datediff(day, @HireDate, @TerminationDate) <= 0)
							Begin
								set @ReturnCode = 14
                					GoTo ReturnMessage
							End
					END
				Else
					BEGIN
						set @ReturnCode = 7
                				GoTo ReturnMessage
					END
			END
		If @DeathDate is not null
			BEGIN
				If (@FutureEventsFlag > 0)
					BEGIN
						If (Datediff(day, @HireDate, @DeathDate) <= 0)
							Begin
								set @ReturnCode = 19
                					GoTo ReturnMessage
							End
					END
				Else
					BEGIN
						set @ReturnCode = 8
                				GoTo ReturnMessage
					END
			END 
		If (@RetirementDate is  not null) and (DateDiff(day, @HireDate, @RetirementDate) <= 0)
			BEGIN
				set @ReturnCode = 9
                		GoTo ReturnMessage 
			END                        
 		If (@LastTerminationDate is not null) and (DateDiff(day,@LastTerminationDate, @HireDate) <= 0)
			BEGIN
				set @ReturnCode = 10
                		GoTo ReturnMessage 
			END           		
		If (@LeaveofAbsenceDate is null) and (@ReturnLOADate is not null) 
			BEGIN
				set @ReturnCode = 120
                		GoTo ReturnMessage 
			END
		If (@LeaveofAbsenceDate is not null) and (@ReturnLOADate is  null) 
			BEGIN
				set @ReturnCode = 121
                		GoTo ReturnMessage 
			END
		If  (@LTDDate  is  null) and (@LTDReturnDate  is not null)
			BEGIN
				set @ReturnCode = 122
                		GoTo ReturnMessage 
			END
		If (@LTDDate is not null) and (@LTDReturnDate is  null) 
			BEGIN
				set @ReturnCode = 123
                		GoTo ReturnMessage 
			END
		If (@LeaveofAbsenceDate is not null) and (@ReturnLOADate is not null) and (DateDiff(day,@ReturnLOADate, @LeaveofAbsenceDate) >= 0)
			BEGIN
				set @ReturnCode = 11
                		GoTo ReturnMessage 
			END

		If (@LTDDate  is not null) and (@LTDReturnDate  is not null) and (DateDiff(day,@LTDReturnDate, @LTDDate) >= 0)
			BEGIN
				set @ReturnCode = 12
                		GoTo ReturnMessage 
			END
	                                   
 	END 

If @ClassDate is null
	set @ClassDate = @HireDate
Else
	if  DateDiff(day,@ClassDate, @HireDate) > 0
		BEGIN
			set @ReturnCode = 4
        	      	GoTo ReturnMessage
		END

If @AddressChangeDate is null
	set @AddressChangeDate = @HireDate
Else  
	BEGIN
	If  DateDiff(day,@AddressChangeDate , @HireDate) > 0
		BEGIN
			set @ReturnCode = 5
               		GoTo ReturnMessage
		END
	If (@FutureEventsFlag = 0 and DateDiff(day,@AddressChangeDate , getDate()) < 0)
		BEGIN
			set @ReturnCode = 131
               		GoTo ReturnMessage
		END
	END

If @LocationChangeDate is null
	set @LocationChangeDate = @HireDate
Else 
	If DateDiff(day,@LocationChangeDate, @HireDate) > 0
		BEGIN
			set @ReturnCode = 6
                	GoTo ReturnMessage	
		END
--termination 
If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or 
     	   @eePersonStatusID = 15 or @eePersonStatusID = 16
	BEGIN
		If @TerminationDate is  null
			BEGIN	
				set @ReturnCode = 13
                		GoTo ReturnMessage
			END
		Else If DateDiff(day,@TerminationDate, @HireDate) >= 0
			BEGIN
				set @ReturnCode = 14
                		GoTo ReturnMessage
			END 
		If @RetirementDate is not null
			BEGIN	
				set @ReturnCode = 15
                		GoTo ReturnMessage
			END 
		If (@LeaveofAbsenceDate is null) and (@ReturnLOADate is not null) 
			BEGIN
				set @ReturnCode = 120
                		GoTo ReturnMessage 
			END
		If (@LeaveofAbsenceDate is not null) and (@ReturnLOADate is  null) 
			BEGIN
				set @ReturnCode = 121
                		GoTo ReturnMessage 
			END
		If  (@LTDDate  is  null) and (@LTDReturnDate  is not null)
			BEGIN
				set @ReturnCode = 122
                		GoTo ReturnMessage 
			END
		If (@LTDDate is not null) and (@LTDReturnDate is  null) 
			BEGIN
				set @ReturnCode = 123
                		GoTo ReturnMessage 
			END
		If (@LTDDate  is not null) and (@LTDReturnDate  is not null)
			 BEGIN
				If (DateDiff(day,@LTDReturnDate,@LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage
					END
				 If DateDiff(day,@LTDReturnDate, @TerminationDate) < 0 
					BEGIN
						set @ReturnCode = 16
                					GoTo ReturnMessage
					END
			END  
		If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate  is not null) 
			BEGIN
				If (DateDiff(day,@ReturnLOADate,@LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage
					END
				If DateDiff(day,@ReturnLOADate,@TerminationDate) < 0
					BEGIN
						set @ReturnCode = 17
                					GoTo ReturnMessage
					END
			END
		If @DeathDate is not null
			BEGIN
				set @ReturnCode = 8
                		GoTo ReturnMessage
			END                                		                             		
	END

--Death
 if @eePersonStatusID = 2
	BEGIN 
		If @DeathDate is null
			BEGIN
				set @ReturnCode =18
                		GoTo ReturnMessage 
			END
		Else If DateDiff(day,@DeathDate , @HireDate) >= 0
			BEGIN
				set @ReturnCode =19
                		GoTo ReturnMessage
			END

		If DateDiff(day,@DeathDate , GetDate()) < 0
			BEGIN
				set @ReturnCode = 87
                		GoTo ReturnMessage
			END
		If (@TerminationDate  is not null) and (DateDiff(day,@DeathDate, @TerminationDate) >= 0)
			BEGIN
				set @ReturnCode = 20
                		GoTo ReturnMessage
			END
		If (@RetirementDate  is not null) and (DateDiff(day,@DeathDate , @RetirementDate) >= 0)
			BEGIN
				set @ReturnCode = 21
                		GoTo ReturnMessage
			END	
		If (@LeaveofAbsenceDate is null) and (@ReturnLOADate is not null) 
			BEGIN
				set @ReturnCode = 120
                		GoTo ReturnMessage 
			END
		If (@LeaveofAbsenceDate is not null) and (@ReturnLOADate is  null) 
			BEGIN
				set @ReturnCode = 121
                		GoTo ReturnMessage 
			END
		If  (@LTDDate  is  null) and (@LTDReturnDate  is not null)
			BEGIN
				set @ReturnCode = 122
                		GoTo ReturnMessage 
			END
		If (@LTDDate is not null) and (@LTDReturnDate is  null) 
			BEGIN
				set @ReturnCode = 123
                		GoTo ReturnMessage 
			END
		If (@LTDDate  is not null) and (@LTDReturnDate  is not null)
			BEGIN
			 	If (DateDiff(day,@LTDReturnDate , @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage
					END
				If DateDiff(day,@LTDReturnDate, @DeathDate) < 0
					BEGIN
						set @ReturnCode = 22
                					GoTo ReturnMessage
					END 
			END 
		If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate  is not null)
			BEGIN
				If (DateDiff(day,@ReturnLOADate, @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage
					END
				If DateDiff(day,@ReturnLOADate, @DeathDate) < 0 
					BEGIN
						set @ReturnCode = 23
                					GoTo ReturnMessage
					END
			END
	END 

--Retirement
 if @eePersonStatusID = 3 or @eePersonStatusID = 9
	BEGIN 
		If @RetirementDate is  null
			BEGIN	
				set @ReturnCode = 24
                		GoTo ReturnMessage
			END 
		Else If DateDiff(day,@RetirementDate, @HireDate) >= 0
			BEGIN
				set @ReturnCode = 57
				GoTo ReturnMessage
			END
		If (@TerminationDate is not null)  and (DateDiff(day, @TerminationDate , @HireDate) >= 0)
			BEGIN
				set @ReturnCode = 14
                		GoTo ReturnMessage
			END
		If (@TerminationDate is not null)  and (DateDiff(day,@RetirementDate , @TerminationDate) >= 0)
			BEGIN
				set @ReturnCode = 25
                		GoTo ReturnMessage
			END
		If (@LeaveofAbsenceDate is null) and (@ReturnLOADate is not null) 
			BEGIN
				set @ReturnCode = 120
                		GoTo ReturnMessage 
			END
		If (@LeaveofAbsenceDate is not null) and (@ReturnLOADate is  null) 
			BEGIN
				set @ReturnCode = 121
                		GoTo ReturnMessage 
			END
		If  (@LTDDate  is  null) and (@LTDReturnDate  is not null)
			BEGIN
				set @ReturnCode = 122
                		GoTo ReturnMessage 
			END
		If (@LTDDate is not null) and (@LTDReturnDate is  null) 
			BEGIN
				set @ReturnCode = 123
                		GoTo ReturnMessage 
			END
		If (@LTDDate  is not null) and (@LTDReturnDate  is not null) 
			BEGIN
				If (DateDiff(day,@LTDReturnDate , @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage
					END
				If DateDiff(day,@LTDReturnDate, @RetirementDate) < 0
					BEGIN
						set @ReturnCode = 26
                					GoTo ReturnMessage
					END
			END  
		If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate  is not null) 
			BEGIN
				If (DateDiff(day,@ReturnLOADate, @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage
					END
				If DateDiff(day,@ReturnLOADate,@RetirementDate) < 0
					BEGIN
						set @ReturnCode = 27
                					GoTo ReturnMessage
					END
			END
		If @DeathDate is not null
			BEGIN
				set @ReturnCode = 8
                		GoTo ReturnMessage 
			END                               		                 
	END

--Leave of Absence
 if @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
	BEGIN 
		If @LeaveofAbsenceDate is  null	
			BEGIN
				set @ReturnCode = 28
                		GoTo ReturnMessage
			END 
		If (@ReturnLOADate is  not null) and (DateDiff(day,@ReturnLOADate, @LeaveofAbsenceDate) >= 0)
			BEGIN	
				set @ReturnCode = 11
                		GoTo ReturnMessage 
			END	
		If DateDiff(day,@LeaveofAbsenceDate, @HireDate) >= 0
			BEGIN
				set @ReturnCode = 30
                		GoTo ReturnMessage
			END
		If @TerminationDate is  not null
			BEGIN	
				set @ReturnCode = 31
                		GoTo ReturnMessage
			END 
		If @DeathDate is not null
			BEGIN
				set @ReturnCode = 8
                		GoTo ReturnMessage
			END          
		If (@RetirementDate is not null)  and (DateDiff(day,@RetirementDate, @HireDate) <= 0)
			BEGIN
				set @ReturnCode = 9
                		GoTo ReturnMessage
			END
		If  (@LTDDate  is  null) and (@LTDReturnDate  is not null)
			BEGIN
				set @ReturnCode = 122
                		GoTo ReturnMessage 
			END
		If (@LTDDate  is not null) 
			BEGIN
				if (@LTDReturnDate  is  null)
					BEGIN 
						set @ReturnCode = 32
						GoTo ReturnMessage
					END

				if DateDiff(day,@LTDReturnDate, @LTDDate) >= 0
					BEGIN
						set @ReturnCode = 12
                				GoTo ReturnMessage
					END 
			END      		                 
	END

--LTD
 if @eePersonStatusID = 17
	BEGIN 
		If @LTDDate is  null
			BEGIN	
				set @ReturnCode = 33
                		GoTo ReturnMessage
			END 
		If (@LTDReturnDate is  not null) and (DateDiff(day,@LTDReturnDate, @LTDDate) >= 0)
			BEGIN
				set @ReturnCode = 12
                		GoTo ReturnMessage 
			END	
		If DateDiff(day,@LTDDate, @HireDate) >= 0
			BEGIN
				set @ReturnCode = 35
                		GoTo ReturnMessage
			END
		If @TerminationDate is  not null
			BEGIN	
				set @ReturnCode = 31
                		GoTo ReturnMessage
			END 
		If @DeathDate is not null
			BEGIN
				set @ReturnCode = 8
                		GoTo ReturnMessage 
			END      
		If (@RetirementDate  is not null)  and (DateDiff(day,@RetirementDate, @HireDate) <= 0)
			BEGIN
				set @ReturnCode = 9
                		GoTo ReturnMessage
			END
		If (@LeaveofAbsenceDate is null) and (@ReturnLOADate is not null) 
			BEGIN
				set @ReturnCode = 120
                		GoTo ReturnMessage 
			END
		If (@LeaveofAbsenceDate  is not null) 
			BEGIN
				if (@ReturnLOADate  is  null)
					BEGIN 
						set @ReturnCode = 36
						GoTo ReturnMessage
					END
				if DateDiff(day,@ReturnLOADate, @LeaveofAbsenceDate) >= 0
					BEGIN
						set @ReturnCode = 11
                				GoTo ReturnMessage
					END 
			END       		                 
	END 

ReturnMessage:
	If @ReturnCode is Null
		Select @ValidMessage = 'There is an Errror but Error Message not defined'
	Else 
		Begin
			Select @ValidMessage = Message from eePersonValidationMessage where ErrorID = @ReturnCode

			If @ShowNewDate = 1
				Select @ValidMessage = @ValidMessage + ltrim(datepart(month,Dateadd(day, @NbOfDaysInFuture,getdate())))+ '/'+ ltrim(datepart(day,Dateadd(day, @NbOfDaysInFuture,getdate())))+ '/'+ ltrim(datepart(year,Dateadd(day, @NbOfDaysInFuture,getdate())))
		end

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

