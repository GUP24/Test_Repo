SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		Person profile for Old Person Update of census info.
CAMPUS VERSION: 4.5
DATE CREATED:	07/23/2001
AUTHOR: 	Tamara
USED AT		Used to validated data modified on Profile screen of campus
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
1/09/2003	Pradeep			Add encryption Logic
6/13/2005	yogesh			This was returning an LOA message for an LTD Change Status
							Replaced ErrorID = 129 with 132 on the LTD to Active case. TD 4172
2/6/2008	Subhash			Changes included for Future New Hires for Rel: JSLv2008.1
08/08/08	Subhash			EmployeeID Added for Campus 8.9 Release; Unique per Employer; Olympics started today in China :)
********************************************************************************/
CREATE PROCEDURE STAGE.Stp_CheckOldPersonValidation 
        @PersonsID int,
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
		@EmployeeID varchar(50),
        @ValidMessage varchar(255) Output,
        @ReturnCode int OutPut
As

set  TEXTSIZE 2000
set @ReturnCode = 0

--Declare @Old_PersonsID int
Declare @Old_EmployersID int
Declare @Old_SSN char(11)
Declare @Old_eePersonStatusID int 
Declare @Old_HireDate  smalldatetime
Declare @Old_DateOfBirth smalldatetime
Declare @Old_DeathDate smalldatetime
Declare @Old_TerminationDate smalldatetime
Declare @Old_RetirementDate smalldatetime
Declare @Old_LeaveofAbsenceDate smalldatetime
Declare @Old_ReturnLOADate smalldatetime
Declare @Old_LTDDate smalldatetime
Declare @Old_LTDReturnDate smalldatetime
Declare @Old_LocationChangeDate smalldatetime
Declare @Old_AddressChangeDate smalldatetime
Declare @Old_LastTerminationDate smalldatetime
Declare @Old_ClassDate smalldatetime

Select  @Old_EmployersID = EmployersID, @Old_SSN = SSN, @Old_eePersonStatusID = eePersonStatusID, @Old_HireDate = HireDate, @Old_DateOfBirth =DateOfBirth,   
            @Old_DeathDate = DeathDate, @Old_TerminationDate = TerminationDate, @Old_RetirementDate = RetirementDate,  
            @Old_LeaveofAbsenceDate = LeaveofAbsenceDate, @Old_ReturnLOADate =  LeaveofAbsenceReturnDate, @Old_LTDDate = LTDDate, 
            @Old_LTDReturnDate = LTDReturnDate, @Old_LocationChangeDate = LocationChangeDate, @Old_AddressChangeDate = AddressChangeDate,
            @Old_LastTerminationDate = LastTerminationDate, @Old_ClassDate = ClassDate  from Persons where PersonsID = @PersonsID

Declare @FutureEventsFlag int, @NbOfDaysInFuture int, @ShowNewDate tinyint, @ClsCngDays int, 
		@StActive int, @StACobra int, @StTCobra int, @StRet int, @StRetwPay int, @StLayOff int, @StTerm int, @StTermwPay int, @StTermwSev int, @StTermMis int

Select @FutureEventsFlag = FutureEventsFlag
From Employers 
Where EmployersID = @Old_EmployersID

If @FutureEventsFlag > 0
BEGIN
	exec stp_S_GetEventFutureDays @Old_EmployersID, 22, @ClsCngDays output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 40, @StActive output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 45, @StACobra output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 44, @StTCobra output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 41, @StRet output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 47, @StRetwPay output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 43, @StLayOff output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 36, @StTerm output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 50, @StTermwPay output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 49, @StTermwSev output
	exec stp_S_GetEventFutureDays @Old_EmployersID, 51, @StTermMis output
END

If @Old_SSN <> @SSN
	BEGIN
		If exists(Select * from Persons where SSN = @SSN and EmployersID = @Old_EmployersID)
			BEGIN
				set @ReturnCode = 1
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
		If ((@DateOfBirth is not Null) and (@Old_DateOfBirth is Null)) or
  		  (@Old_DateOfBirth is not Null) and (DateDiff(dd, @DateOfBirth, @Old_DateOfBirth) <> 0)
			Begin
				If (DateDiff(dd, @DateOfBirth , @HireDate) <= 0) or  (DateDiff(dd, @DateOfBirth , getDate()) <= 0) 
					BEGIN
						set @ReturnCode = 84
 	       	       			             GoTo ReturnMessage
					END
			END
		If  DateDiff(dd, @HireDate, @Old_HireDate) <> 0
			Begin 
				If DateDiff(dd,  @HireDate, @DateOfBirth ) >= 0 
					BEGIN
						set @ReturnCode = 85
 	       	       			GoTo ReturnMessage
					END
			END
	END

If (@ClassDate is not null) 
 	BEGIN
		If DateDiff(dd,@ClassDate, @HireDate) > 0
			Begin
				set @ReturnCode = 4
        	    GoTo ReturnMessage
			End
		Else If (@FutureEventsFlag > 0) and (DateDiff(day, getdate(), @ClassDate ) > @ClsCngDays)
			Begin
				set @NbOfDaysInFuture = @ClsCngDays
				set @ShowNewDate = 1
				set @ReturnCode = 135
					GoTo ReturnMessage
			End
	END

If  (@AddressChangeDate is not null) and ( DateDiff(dd,@AddressChangeDate , @HireDate) > 0)
	BEGIN
		set @ReturnCode = 5
               		GoTo ReturnMessage
	END
If (@FutureEventsFlag = 0) and DateDiff(day,@AddressChangeDate , getDate()) < 0
	BEGIN
		set @ReturnCode = 131
           		GoTo ReturnMessage
	END

If (@LocationChangeDate is not null) and (DateDiff(dd,@LocationChangeDate, @HireDate) > 0)
	BEGIN
		set @ReturnCode = 6
                		GoTo ReturnMessage	
	END

If (@EmployeeID is not NULL)
	BEGIN
		If (Select count(*) from Persons Where EmployersID = @Old_EmployersID and EmployeeID = @EmployeeID and PersonsID != @PersonsID) > 0
			BEGIN
				set @ReturnCode = 139
					GoTo ReturnMessage
			END
	END


--Termination
If @Old_eePersonStatusID = 1 or @Old_eePersonStatusID = 5 or @Old_eePersonStatusID = 13 or
     	   @Old_eePersonStatusID = 15 or @Old_eePersonStatusID = 16
	BEGIN 
		--Termination 
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or 
     	   		@eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If @TerminationDate is Null
					BEGIN
						set @ReturnCode = 13
                					GoTo ReturnMessage
					END

				Else if  DateDiff(dd, @TerminationDate , @HireDate) >= 0
					BEGIN
						set @ReturnCode = 38
 	               				GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If  DateDiff(dd, @TerminationDate , getDate()) < 0
							BEGIN
								set @ReturnCode = 125
 	               						GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 1) and (Datediff(day, getdate(), @TerminationDate) > @StTerm) 
							Begin
								set @NbOfDaysInFuture = @StTerm
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 5) and (Datediff(day, getdate(), @TerminationDate) > @StLayOff) 
							Begin
								set @NbOfDaysInFuture = @StLayOff
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 13) and (Datediff(day, getdate(), @TerminationDate) > @StTermwSev) 
							Begin
								set @NbOfDaysInFuture = @StTermwSev
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 15) and (Datediff(day, getdate(), @TerminationDate) > @StTermwPay) 
							Begin
								set @NbOfDaysInFuture = @StTermwPay
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 16) and (Datediff(day, getdate(), @TerminationDate) > @StTermMis) 
							Begin
								set @NbOfDaysInFuture = @StTermMis
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
					END


				If @RetirementDate is not null
					BEGIN	
						set @ReturnCode = 15
                					GoTo ReturnMessage
					END 
				If (@LTDDate  is not null) and (@LTDReturnDate  is not null) 
					BEGIN
						If (DateDiff(dd,@LTDReturnDate,@LTDDate) >= 0)
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage
							END
					
						If DateDiff(dd, @LTDReturnDate, @TerminationDate) < 0 
							BEGIN
								set @ReturnCode = 39
                							GoTo ReturnMessage
							END
					END
				If (@LTDDate  is  null) and (@LTDReturnDate is not Null)
					BEGIN
						set @ReturnCode = 34
                					GoTo ReturnMessage					
					END							  
				If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate is not null)
					BEGIN
						 If DateDiff(dd, @ReturnLOADate, @LeaveofAbsenceDate) >= 0
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage
							END

					 	If DateDiff(dd,@ReturnLOADate,@TerminationDate) < 0
							BEGIN
								set @ReturnCode = 40
                							GoTo ReturnMessage
							END
					END
				If (@LeaveofAbsenceDate is null) and (@ReturnLOADate is not Null)
					BEGIN
						set @ReturnCode = 29
                					GoTo ReturnMessage					
					END					
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage
					END                                		                             			
			END
		--Termination/Death
		If @eePersonStatusID = 2
			BEGIN 
				If @DeathDate is null
					BEGIN
						set @ReturnCode =18
                					GoTo ReturnMessage 
					END

				Else If (@TerminationDate  is not null) and (DateDiff(dd,@DeathDate , @TerminationDate) > 0)
					BEGIN
						set @ReturnCode = 20
                					GoTo ReturnMessage
					END
				If  (DateDiff(dd,@DeathDate , Getdate()) < 0)
					BEGIN
							set @ReturnCode = 87
                						GoTo ReturnMessage
					END
				If @RetirementDate is not null
					BEGIN
						set @ReturnCode = 15
                					GoTo ReturnMessage 
					END
				If (@LTDDate  is  null) and (@LTDReturnDate  is not null) 
					BEGIN
						set @ReturnCode = 122
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate  is null) and (@ReturnLOADate  is not null)
					BEGIN
						set @ReturnCode = 120
                					GoTo ReturnMessage 
					END
				If (@LTDDate  is not null) and (@LTDReturnDate  is not null) 
					BEGIN
						If (DateDiff(dd,@LTDReturnDate , @LTDDate) >= 0)
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage
							END
				 		If (@TerminationDate  is not null) and (DateDiff(dd, @LTDReturnDate, @TerminationDate) < 0)
							BEGIN
								set @ReturnCode = 80
                							GoTo ReturnMessage
							END 
					END 
				If (@LTDDate is  null) and (@LTDReturnDate is not Null)
					BEGIN
						set @ReturnCode = 32
                					GoTo ReturnMessage 
					END
 
				If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate  is not null)
					BEGIN
 						If (DateDiff(dd, @ReturnLOADate, @LeaveofAbsenceDate) >= 0)
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage
							END
				 		If (@TerminationDate  is not null) and (DateDiff(dd, @ReturnLOADate, @TerminationDate) < 0 )
							BEGIN
								set @ReturnCode = 81
                							GoTo ReturnMessage
							END
					END
				If (@LeaveofAbsenceDate is not  Null) and (@ReturnLOADate is Null)
					BEGIN
						set @ReturnCode = 36
                					GoTo ReturnMessage
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and  (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage
					END
			END 
		--Termination/Retirement		
		If @eePersonStatusID = 3 Or @eePersonStatusID = 9
			BEGIN
				If @RetirementDate is null
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If (DateDiff(dd, @RetirementDate , getDate()) < 0)
							BEGIN
								set @ReturnCode = 126
                							GoTo ReturnMessage
							END
						Else If  (@TerminationDate is not Null) and (DateDiff(dd, @RetirementDate , @TerminationDate) > 0)
							BEGIN
								set @ReturnCode = 25
                							GoTo ReturnMessage
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 3) and (DateDiff(day, getdate(), @RetirementDate) > @StRet)
							Begin
								set @NbOfDaysInFuture = @StRet
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
						else If (@eePersonStatusID = 9) and (DateDiff(day, getdate(), @RetirementDate) > @StRetwPay)
							Begin
								set @NbOfDaysInFuture = @StRetwPay
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
					END
				If (@LTDDate  is  null) and (@LTDReturnDate  is not null) 
					BEGIN
						set @ReturnCode = 122
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate  is  null) and (@ReturnLOADate  is not null)
					BEGIN
						set @ReturnCode = 120
                					GoTo ReturnMessage 
					END
				If (@LTDDate  is not null) and (@LTDReturnDate  is not null) 
					BEGIN
						If DateDiff(dd,@LTDReturnDate , @LTDDate) >= 0
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage
							END
						If (@TerminationDate is not Null) and (DateDiff(dd, @LTDReturnDate, @TerminationDate) < 0)
							BEGIN
								set @ReturnCode = 80
                							GoTo ReturnMessage
							END 
					END
				If (@LTDDate is not null) and (@LTDReturnDate is Null)
					BEGIN
						set @ReturnCode = 32
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate  is not null) 
					BEGIN
						If (DateDiff(dd, @ReturnLOADate, @LeaveofAbsenceDate) >= 0)
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage
							END

						 If (@TerminationDate is not Null) and  (DateDiff(dd, @ReturnLOADate,  @TerminationDate) < 0 )
							BEGIN
								set @ReturnCode = 81
                							GoTo ReturnMessage
							END
					END
				If (@LeaveofAbsenceDate is not Null) and (@ReturnLOADate is Null)
					BEGIN
						set @ReturnCode = 36
                					GoTo ReturnMessage
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage
					END
			END
		--Termination/LTD 		
		If @eePersonStatusID = 17
			BEGIN
				set @ReturnCode = 42
                			GoTo ReturnMessage
			END
		--Termination/LOA
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
			BEGIN
				set @ReturnCode = 90
                			GoTo ReturnMessage
			END		
		--Termination/Cobra
		If  @eePersonStatusID = 6 
			BEGIN
				set @ReturnCode = 91
                			GoTo ReturnMessage
			END	
		--Termination/ActiveCobra
		If  @eePersonStatusID = 7 
			BEGIN
				If (@FutureEventsFlag > 0) and (DateDiff(day, getdate(), @TerminationDate) > @StACobra)
					BEGIN
						set @NbOfDaysInFuture = @StACobra
						set @ReturnCode = 136
						set @ShowNewDate = 1
							GoTo ReturnMessage
					END
			END
		--Termination/Surviving Spouse
		--If  @eePersonStatusID = 11 or @eePersonStatusID = 12
			--BEGIN
				--set @ReturnCode = 92
                			--GoTo ReturnMessage
			--END		
		--Termination/Active - COBRA
		--If @eePersonStatusID = 7
			--BEGIN
				--If @TerminationDate is not Null 
				--	BEGIN
				--		set @ReturnCode = 7
                			--		GoTo ReturnMessage					
				--	END
				--If (@Old_TerminationDate is not Null) and (DateDiff(dd, @HireDate,  @Old_TerminationDate) >= 0) 
				--	BEGIN
				--		set @ReturnCode = 44
                			--		GoTo ReturnMessage					
				--	END
				--If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				--   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				--  ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
				--	BEGIN
				--		set @ReturnCode = 45
                			--		GoTo ReturnMessage 
				--	END
				--If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				--   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				--   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <> 0 )
				--	BEGIN
				--		set @ReturnCode = 46
                			--		GoTo ReturnMessage 
				--	END
				--If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				--   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				--   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
				--	BEGIN
				--		set @ReturnCode = 47
                			--		GoTo ReturnMessage 
				--	END
				--If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				--   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				--   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
				--	BEGIN
				--		set @ReturnCode = 48
                			--		GoTo ReturnMessage 
				--	END
	
				--If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				 --  ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				 --  ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
				--	BEGIN
				--		set @ReturnCode = 49
                			--		GoTo ReturnMessage 
				--	END
				--If @DeathDate is not null
				--	BEGIN
				--		set @ReturnCode = 8
                			--		GoTo ReturnMessage 
				--	END
			--END
		--Termination/Active
		If @eePersonStatusID = 14
			BEGIN
				If @TerminationDate is  not null
					BEGIN
						set @ReturnCode = 31
                					GoTo ReturnMessage 
					END	
				If  DateDiff(dd, @HireDate, @Old_HireDate) >0
					BEGIN
						set @ReturnCode = 43
                					GoTo ReturnMessage 
					END	
				If (@FutureEventsFlag > 0) 
					BEGIN
						If (DateDiff(day, getdate(), @HireDate) > @StActive)
							BEGIN
								set @NbOfDaysInFuture = @StActive
								set @ReturnCode = 134
								set @ShowNewDate = 1
									GoTo ReturnMessage
							END
					END
				Else If  DateDiff(dd, @HireDate, getDate()) <0
					BEGIN
						set @ReturnCode = 124
                					GoTo ReturnMessage 
					END	
				If  (DateDiff(dd, @HireDate, @Old_HireDate)  <> 0) 
					BEGIN
						If  (@Old_TerminationDate is not Null) and  (DateDiff(dd, @HireDate, @Old_TerminationDate)  >= 0 )
							BEGIN
								set @ReturnCode = 44
                							GoTo ReturnMessage 
							END
					END	
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <> 0 )
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
	
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
	
				If @DeathDate is  not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	

			END
		
	END
--Death
If @Old_eePersonStatusID = 2
	BEGIN
		---Death/Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN
				set @ReturnCode = 50
                			GoTo ReturnMessage 

			END
		---Death/Death
		If @eePersonStatusID = 2
			BEGIN
				If ((@DeathDate is not Null) and (@Old_DeathDate is Null)) or
				   ((@DeathDate is  Null) and (@Old_DeathDate is not Null)) or
				   ((@DeathDate is not Null) and (@Old_DeathDate is  not Null)) and (DateDiff(dd, @DeathDate,  @Old_DeathDate) <> 0)
					BEGIN
						If  (@DeathDate is  not Null) and (DateDiff(dd, @DeathDate,  @HireDate)  > 0)
							BEGIN
								set @ReturnCode = 51
                							GoTo ReturnMessage 
							END
						If (@DeathDate is  not Null) and (DateDiff(dd,@DeathDate , Getdate()) < 0)
							BEGIN
								set @ReturnCode = 87
                							GoTo ReturnMessage
							END
					END
				If  @DeathDate is  Null
					BEGIN
						set @ReturnCode = 18
                					GoTo ReturnMessage 
					END

				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 

					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END		
		---Death/Retirement
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				set @ReturnCode = 53
                			GoTo ReturnMessage 

			END
		--Death/-LTD
		If @eePersonStatusID = 17 
			BEGIN
				set @ReturnCode = 54
                			GoTo ReturnMessage 
			END
		---Death/Leave of Absence
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20 
			BEGIN
				set @ReturnCode = 55
                			GoTo ReturnMessage 
			END
		---Death/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7 
			BEGIN
				set @ReturnCode = 89
                			GoTo ReturnMessage 
			END
		---Death/Surviving Spouse
		If @eePersonStatusID = 11
			BEGIN
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <> 0 )
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
	
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41

                					GoTo ReturnMessage 
					END
				If ( (@Old_DeathDate is Null) and (@DeathDate is not Null)) or
				   ( (@Old_DeathDate is not Null) and (@DeathDate is Null)) or
				   ( (@Old_DeathDate is not Null) and (@DeathDate is not Null)) and  (DateDiff(dd, @DeathDate,  @Old_DeathDate) <>0)
					BEGIN
						set @ReturnCode = 69
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END
		---Death/Retired Surviving Spouse
		If @eePersonStatusID = 12
			BEGIN
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <> 0 )
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
	
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_DeathDate is Null) and (@DeathDate is not Null)) or
				   ( (@Old_DeathDate is not Null) and (@DeathDate is Null)) or
				   ( (@Old_DeathDate is not Null) and (@DeathDate is not Null)) and  (DateDiff(dd, @DeathDate,  @Old_DeathDate) <>0)
					BEGIN
						set @ReturnCode = 69
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END

			END
		---Death/--Active
		If @eePersonStatusID = 14
			BEGIN
				If @DeathDate is  not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
				If  DateDiff(dd, @HireDate, @Old_HireDate) >0
					BEGIN
						set @ReturnCode = 43
                					GoTo ReturnMessage 
					END	
				If (@FutureEventsFlag > 0) and (DateDiff(day, getdate(), @HireDate) > @StActive)
					BEGIN
						set @NbOfDaysInFuture = @StActive
						set @ReturnCode = 134
						set @ShowNewDate = 1
							GoTo ReturnMessage
					END
					
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN

						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END

				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @TerminationDate is  not null
					BEGIN
						set @ReturnCode = 7
                					GoTo ReturnMessage 
					END	
			END								
	END	
--Retirement
If @Old_eePersonStatusID = 3 or @Old_eePersonStatusID = 9
	BEGIN
		--Retiremen/Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
		BEGIN
			set @ReturnCode = 56
                		GoTo ReturnMessage 

		END
		--Death
		If @eePersonStatusID = 2
			BEGIN
				If @DeathDate is  null
					BEGIN
						set @ReturnCode =18
                					GoTo ReturnMessage 
					END	
				If (@RetirementDate is not null) and (DateDiff(dd, @DeathDate, @RetirementDate) >= 0)
					BEGIN
						set @ReturnCode = 21
                					GoTo ReturnMessage 
					END	
				If  (DateDiff(dd,@DeathDate , Getdate()) < 0)
					BEGIN
						set @ReturnCode = 87
                					GoTo ReturnMessage
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48

                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END								
		--Retirement/--Retirement
		If @eePersonStatusID = 3 Or @eePersonStatusID = 9
			BEGIN								
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)					
					BEGIN
						If  (@RetirementDate is not Null) and (DateDiff(dd, @RetirementDate,  @HireDate)  >= 0)
							BEGIN
								set @ReturnCode = 59
                							GoTo ReturnMessage 
							END
					END
				If  (@RetirementDate is Null) 
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END			

				If (@FutureEventsFlag = 0)
					BEGIN
						If  DateDiff(dd, @RetirementDate,  getDate())  < 0
							BEGIN
								set @ReturnCode = 126
                							GoTo ReturnMessage 
							END	
					END
				Else
					BEGIN
						If (@eePersonStatusID = 3) and (DateDiff(day, getdate(), @RetirementDate) > @StRet)
							Begin
								set @NbOfDaysInFuture = @StRet
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
						else If (@eePersonStatusID = 9) and (DateDiff(day, getdate(), @RetirementDate) > @StRetwPay)
							Begin
								set @NbOfDaysInFuture = @StRetwPay
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
					END
				If (@TerminationDate is not Null)
					BEGIN  
						If  (@RetirementDate is Null)
							BEGIN
								set @ReturnCode = 24
                								GoTo ReturnMessage
							END
					 	If (DateDiff(dd, @RetirementDate, @TerminationDate) >= 0)
							BEGIN
								set @ReturnCode = 60
                								GoTo ReturnMessage
							END
					END
				If @DeathDate is Not  null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If (@LTDDate  is  null) and (@LTDReturnDate  is not null) 
					BEGIN
						set @ReturnCode = 122
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate  is  null) and (@ReturnLOADate  is not null)
					BEGIN
						set @ReturnCode = 120
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate  is not null) 
					BEGIN
						If (DateDiff(dd, @ReturnLOADate,  @LeaveofAbsenceDate) >= 0)
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage
							END	
						If (@RetirementDate is not Null) and (DateDiff(dd, @ReturnLOADate, @RetirementDate) < 0 )
							BEGIN
								set @ReturnCode = 27
                							GoTo ReturnMessage
							END
					END
				If (@LTDDate  is not null) and (@LTDReturnDate  is not null) 
					BEGIN
						If (DateDiff(dd,@LTDReturnDate , @LTDDate) >= 0)
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage
							END
				
						If  (@RetirementDate is not Null) and (DateDiff(dd, @LTDReturnDate, @RetirementDate) < 0)
							BEGIN
								set @ReturnCode = 26
                							GoTo ReturnMessage
							END
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END
		--Retirement/--LTD	
		If @eePersonStatusID = 17
			BEGIN
				set @ReturnCode = 61
                			GoTo ReturnMessage 
			END
		--Retirement/--Leave of Absence	
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19  or @eePersonStatusID = 20
			BEGIN
				set @ReturnCode = 62
                			GoTo ReturnMessage 
			END
		--Retirement/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN
				set @ReturnCode = 93
                			GoTo ReturnMessage 
			END
		--Retirement/Surviving Spouse	
		If @eePersonStatusID = 11 or @eePersonStatusID = 12
			BEGIN
				set @ReturnCode = 94
                			GoTo ReturnMessage 
			END
		---Retirement/Active	
		If @eePersonStatusID = 14 
			BEGIN							
				If @RetirementDate is Not  null
					BEGIN
						set @ReturnCode = 15
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
				If DateDiff(dd, @HireDate, @Old_HireDate) > 0
					BEGIN
						set @ReturnCode = 43

                					GoTo ReturnMessage
					END 
				If (@FutureEventsFlag > 0) and (DateDiff(day, getdate(), @HireDate) > @StActive)
					BEGIN
						set @NbOfDaysInFuture = @StActive
						set @ReturnCode = 134
						set @ShowNewDate = 1
							GoTo ReturnMessage
					END
				If  DateDiff(dd, @HireDate, @Old_HireDate)  <> 0
					BEGIN
						If   (@Old_RetirementDate is not Null) and (DateDiff(dd, @HireDate, @Old_RetirementDate)  >= 0 )
							BEGIN
								set @ReturnCode = 82
                							GoTo ReturnMessage 
							END
					END	
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
			END	
	END
--Leave of absence
If @Old_eePersonStatusID = 4 or @Old_eePersonStatusID = 10 or @Old_eePersonStatusID = 18 or @Old_eePersonStatusID = 19  or @Old_eePersonStatusID = 20
	BEGIN
		--Leave of absence/--Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN
				If @TerminationDate is  null
					BEGIN
						set @ReturnCode =13
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If DateDiff(dd, @TerminationDate,  getdate()) < 0
							BEGIN
								set @ReturnCode = 125
                							GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 1) and (Datediff(day, getdate(), @TerminationDate) > @StTerm) 
							Begin
								set @NbOfDaysInFuture = @StTerm
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 5) and (Datediff(day, getdate(), @TerminationDate) > @StLayOff) 
							Begin
								set @NbOfDaysInFuture = @StLayOff
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 13) and (Datediff(day, getdate(), @TerminationDate) > @StTermwSev) 
							Begin
								set @NbOfDaysInFuture = @StTermwSev
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 15) and (Datediff(day, getdate(), @TerminationDate) > @StTermwPay) 
							Begin
								set @NbOfDaysInFuture = @StTermwPay
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 16) and (Datediff(day, getdate(), @TerminationDate) > @StTermMis) 
							Begin
								set @NbOfDaysInFuture = @StTermMis
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
					END
				If DateDiff(dd, @TerminationDate,  @HireDate) >= 0
					BEGIN
						set @ReturnCode = 14
                					GoTo ReturnMessage
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
				If (@LeaveofAbsenceDate  is not null) and (DateDiff(dd, @TerminationDate,  @LeaveofAbsenceDate) >= 0)
					BEGIN						
						set @ReturnCode = 63
                					GoTo ReturnMessage
					END		
				If (@ReturnLOADate  is not null)  and( DateDiff(dd, @TerminationDate,  @ReturnLOADate) > 0 )
					BEGIN
						set @ReturnCode = 64
                					GoTo ReturnMessage
					END 
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END

				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END

				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END

			END
		--LOA/Death
		If @eePersonStatusID = 2 
			BEGIN
				If @DeathDate is  null
					BEGIN
						set @ReturnCode =18
                					GoTo ReturnMessage 
					END	
				If  (@LeaveofAbsenceDate  is not null) and (DateDiff(dd, @DeathDate, @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 65
                					GoTo ReturnMessage 
					END	
				If (@DeathDate is  not Null) and (DateDiff(dd,@DeathDate , Getdate()) < 0)
					BEGIN
						set @ReturnCode = 87
                					GoTo ReturnMessage
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END				
				If (@LeaveofAbsenceDate  is not null)  and (@ReturnLOADate  is not null)  
					BEGIN
						If (DateDiff(dd, @ReturnLOADate,  @LeaveofAbsenceDate) >= 0)
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage
							END	
						If  (DateDiff(dd,  @ReturnLOADate, @DeathDate) < 0 )
							BEGIN
								set @ReturnCode = 23
                							GoTo ReturnMessage
							END
					END
			END
		----LOA/Retirement
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				If @RetirementDate is  null
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If (DateDiff(dd, @RetirementDate,  getDate()) < 0)
							BEGIN
								set @ReturnCode = 126
                							GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 3) and (DateDiff(day, getdate(), @RetirementDate) > @StRet)
							Begin
								set @NbOfDaysInFuture = @StRet
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
						else If (@eePersonStatusID = 9) and (DateDiff(day, getdate(), @RetirementDate) > @StRetwPay)
							Begin
								set @NbOfDaysInFuture = @StRetwPay
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
				If  (@Old_LeaveofAbsenceDate is not Null) and (DateDiff(dd, @RetirementDate,  @Old_LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 66
                					GoTo ReturnMessage 
					END	

				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and  (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If   DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END			
				If (@LeaveofAbsenceDate  is not null)  and (@ReturnLOADate  is not null)  
					BEGIN
						If (DateDiff(dd, @ReturnLOADate,  @LeaveofAbsenceDate) >= 0)
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage
							END	
						If DateDiff(dd,  @ReturnLOADate, @RetirementDate) < 0 
							BEGIN
								set @ReturnCode = 27
                							GoTo ReturnMessage
							END
					END
			END
		--LOA/LTD
		If @eePersonStatusID = 17
			BEGIN
				If @LTDDate is  null
					BEGIN
						set @ReturnCode = 33
                					GoTo ReturnMessage 
					END
				If (DateDiff(dd, @LTDDate,  getDate()) < 0)
					BEGIN
						set @ReturnCode = 127
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
				If  (@LeaveofAbsenceDate  is not null)  and (DateDiff(dd, @LTDDate,  @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 67
                					GoTo ReturnMessage 
					END	
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END

				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and  (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
	
				 If (@ReturnLOADate  is not null)  and (DateDiff(dd,  @ReturnLOADate, @LTDDate) < 0 )
					BEGIN
						set @ReturnCode = 68
                					GoTo ReturnMessage
					END

			END
		--LOA/Leave of Absence
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20		
			BEGIN
				If @LeaveofAbsenceDate is  null
					BEGIN
						set @ReturnCode =28
                					GoTo ReturnMessage 
					END	
				If (DateDiff(dd, @LeaveofAbsenceDate,  getDate()) < 0)
					BEGIN
						set @ReturnCode = 128
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and ( DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						 If  (@LeaveofAbsenceDate is not Null) and  (DateDiff(dd, @LeaveofAbsenceDate, @HireDate) >= 0)
							BEGIN
								set @ReturnCode = 83
                							GoTo ReturnMessage 
							
							END
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
			END
		--LOA/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN
				set @ReturnCode = 95
                			GoTo ReturnMessage 
			END
		--LOA/Surviving spouse
		If @eePersonStatusID = 11 or @eePersonStatusID = 12
			BEGIN
				set @ReturnCode = 96
                			GoTo ReturnMessage 
			END
		--LOA/Active
		If @eePersonStatusID = 14
			BEGIN
				If @ReturnLOADate is  null
					BEGIN
						set @ReturnCode = 36
                					GoTo ReturnMessage 
					END	
				If  DateDiff(dd, @ReturnLOADate,  getDate()) < 0
					BEGIN
						set @ReturnCode = 129
                					GoTo ReturnMessage 
					End 
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END			
				If (@LeaveofAbsenceDate is not null) and (DateDiff(dd, @ReturnLOADate,  @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
	
			END
	END
--Cobra-Terminated
If @Old_eePersonStatusID = 6
	BEGIN
		--Cobra-Terminated/--Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN 
				set @ReturnCode = 97
                			GoTo ReturnMessage 
			END
		--Cobra-Terminated/Death
		If @eePersonStatusID = 2
			BEGIN 
				If @DeathDate is null
					BEGIN
						set @ReturnCode =18
                					GoTo ReturnMessage 
					END
				If  (DateDiff(dd,@DeathDate , Getdate()) < 0)
					BEGIN
						set @ReturnCode = 87
                					GoTo ReturnMessage
					END	
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If (@TerminationDate is not Null) and  (DateDiff(dd,@DeathDate , @TerminationDate) >= 0)
					BEGIN
						set @ReturnCode = 20
                					GoTo ReturnMessage
					END	
				If (@RetirementDate is not null)
					BEGIN
						set @ReturnCode =15
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null)
					BEGIN
						set @ReturnCode = 32
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and (@LTDReturnDate is not Null)
					BEGIN
						If DateDiff(dd, @LTDReturnDate , @LTDDate) >= 0
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage 
							END
						If DateDiff(dd, @LTDReturnDate , @TerminationDate) < 0
							BEGIN
								set @ReturnCode = 16
                							GoTo ReturnMessage 
							END
					END
				If (@LeaveofAbsenceDate is not Null)
					BEGIN
						set @ReturnCode = 36
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate is not Null) and (@ReturnLOADate is not Null)
					BEGIN
						If DateDiff(dd, @ReturnLOADate , @LeaveofAbsenceDate) >= 0
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage 
							END
						If DateDiff(dd, @ReturnLOADate , @TerminationDate) < 0
							BEGIN
								set @ReturnCode = 17
                							GoTo ReturnMessage 
							END
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END
		--Cobra-Terminated/Retiremnt
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				If (@DeathDate is not null)
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If (@RetirementDate is null)
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If (@TerminationDate is not Null) and  (DateDiff(dd, @RetirementDate , @TerminationDate) > 0)
					BEGIN
						set @ReturnCode = 98
                					GoTo ReturnMessage
					END
				If (@LTDDate is not Null)
					BEGIN
						set @ReturnCode = 32
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and (@LTDReturnDate is not Null)
					BEGIN
						If DateDiff(dd, @LTDReturnDate , @LTDDate) >= 0
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage 
							END
						If DateDiff(dd, @LTDReturnDate , @TerminationDate) < 0
							BEGIN
								set @ReturnCode = 16
                							GoTo ReturnMessage 
							END
					END
				If (@LeaveofAbsenceDate is not Null)
					BEGIN
						set @ReturnCode = 36
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate is not Null) and (@ReturnLOADate is not Null)
					BEGIN
						If DateDiff(dd, @ReturnLOADate , @LeaveofAbsenceDate) >= 0
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage 
							END
						If DateDiff(dd, @ReturnLOADate , @TerminationDate) < 0
							BEGIN
								set @ReturnCode = 17
                							GoTo ReturnMessage 
							END
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END	
			END
		--Cobra-Terminated/LTD
		If @eePersonStatusID = 17


			BEGIN
				set @ReturnCode = 99
                			GoTo ReturnMessage 
			END	
		--Cobra-Terminated/LOA
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
			BEGIN
				set @ReturnCode = 100
                			GoTo ReturnMessage 
			END	
		--Cobra-Terminated/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN
				set @ReturnCode = 101
                			GoTo ReturnMessage 
			END	
		--Cobra-Terminated/Surviving spouse
		If @eePersonStatusID = 11 or @eePersonStatusID = 12
			BEGIN
				set @ReturnCode = 102
                			GoTo ReturnMessage 
			END	
		--Cobra-Terminated/Active
		If @eePersonStatusID = 14
			BEGIN
				If @TerminationDate is not Null
					BEGIN
						set @ReturnCode = 103
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) >0
					BEGIN
						set @ReturnCode = 43
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag > 0) and (DateDiff(day, getdate(), @HireDate) > @StActive)
					BEGIN
						set @NbOfDaysInFuture = @StActive
						set @ReturnCode = 134
						set @ShowNewDate = 1
							GoTo ReturnMessage
					END

				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						If (@Old_TerminationDate is not Null) and (DateDiff(dd, @HireDate,  @Old_TerminationDate) >= 0)
							BEGIN
								set @ReturnCode = 44
                							GoTo ReturnMessage 
							END
					END

				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <> 0 )
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
	
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
			END	
	END
--Active-Cobra
If @Old_eePersonStatusID = 7
	BEGIN
		--Cobra/--Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN 
				set @ReturnCode = 105
                			GoTo ReturnMessage 
			END
		--Active-Cobra/Death
		If @eePersonStatusID = 2
			BEGIN
				set @ReturnCode = 104
                			GoTo ReturnMessage  
			END		
		--activeCobra/Retiremnt
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				If (@DeathDate is not null)
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If (@RetirementDate is null)
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END


				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If (@TerminationDate is not Null) and  (DateDiff(dd, @RetirementDate , @TerminationDate) > 0)
					BEGIN
						set @ReturnCode = 98
                					GoTo ReturnMessage
					END
				If (@LTDDate is not Null)
					BEGIN
						set @ReturnCode = 32
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and (@LTDReturnDate is not Null)
					BEGIN
						If DateDiff(dd, @LTDReturnDate , @LTDDate) >= 0
							BEGIN
								set @ReturnCode = 12
                							GoTo ReturnMessage 
							END
						If DateDiff(dd, @LTDReturnDate , @TerminationDate) < 0
							BEGIN
								set @ReturnCode = 16
                							GoTo ReturnMessage 
							END
					END
				If (@LeaveofAbsenceDate is not Null)
					BEGIN
						set @ReturnCode = 36
                					GoTo ReturnMessage 
					END
				If (@LeaveofAbsenceDate is not Null) and (@ReturnLOADate is not Null)
					BEGIN
						If DateDiff(dd, @ReturnLOADate , @LeaveofAbsenceDate) >= 0
							BEGIN
								set @ReturnCode = 11
                							GoTo ReturnMessage 
							END
						If DateDiff(dd, @ReturnLOADate , @TerminationDate) < 0
							BEGIN
								set @ReturnCode = 17
                							GoTo ReturnMessage 
							END
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0

					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END	
		--ActiveCobra/LTD
		If @eePersonStatusID = 17
			BEGIN
				set @ReturnCode = 99
                			GoTo ReturnMessage 
			END	
		--activeCobra/LOA
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
			BEGIN
				set @ReturnCode = 100
                			GoTo ReturnMessage 
			END
		--ActiveCobra/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN

				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate, @Old_ReturnLOADate) <> 0 )
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
	
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_DeathDate is Null) and (@DeathDate is not Null)) or
				   ( (@Old_DeathDate is not Null) and (@DeathDate is Null)) or
				   ( (@Old_DeathDate is not Null) and (@DeathDate is not Null)) and  (DateDiff(dd, @DeathDate,  @Old_DeathDate) <>0)
					BEGIN
						set @ReturnCode = 69
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END	
		--activeCobra/surviving spouse
		If @eePersonStatusID = 11 or @eePersonStatusID = 12
			BEGIN
				set @ReturnCode = 106
                			GoTo ReturnMessage 
			END	
		--activeCobra/Active
		If @eePersonStatusID = 14
			BEGIN
				set @ReturnCode = 107
                			GoTo ReturnMessage 
			END	
	END
--Surviving Spouse
/*If @Old_eePersonStatusID = 11 or  @Old_eePersonStatusID = 12
	BEGIN
		--Surviving Spouse/--Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN
				set @ReturnCode = 108
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/--death
		If @eePersonStatusID = 2
			BEGIN
				set @ReturnCode = 109
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/--Retirement
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				set @ReturnCode = 110
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/--LTD
		If @eePersonStatusID = 17
			BEGIN
				set @ReturnCode = 111
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/--LOA
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
			BEGIN
				set @ReturnCode = 112
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/--Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN
				set @ReturnCode = 113
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/--Surviving Spouse
		If @eePersonStatusID = 11 or @eePersonStatusID = 12
			BEGIN
				set @ReturnCode = 114
                			GoTo ReturnMessage 
			END
		--Surviving Spouse/-Active
		If @eePersonStatusID = 6 or @eePersonStatusID = 14
			BEGIN
				set @ReturnCode = 115
                			GoTo ReturnMessage 
			END
	END
*/
--Active
If @Old_eePersonStatusID = 14
	BEGIN
		--Active/--Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16
			BEGIN 
				If @TerminationDate is  null
					BEGIN
						set @ReturnCode = 13
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If (DateDiff(dd, @TerminationDate,  getDate()) < 0 )
							BEGIN
								set @ReturnCode = 125
                							GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 1) and (Datediff(day, getdate(), @TerminationDate) > @StTerm) 
							Begin
								set @NbOfDaysInFuture = @StTerm
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 5) and (Datediff(day, getdate(), @TerminationDate) > @StLayOff) 
							Begin
								set @NbOfDaysInFuture = @StLayOff
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 13) and (Datediff(day, getdate(), @TerminationDate) > @StTermwSev) 
							Begin
								set @NbOfDaysInFuture = @StTermwSev
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 15) and (Datediff(day, getdate(), @TerminationDate) > @StTermwPay) 
							Begin
								set @NbOfDaysInFuture = @StTermwPay
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 16) and (Datediff(day, getdate(), @TerminationDate) > @StTermMis) 
							Begin
								set @NbOfDaysInFuture = @StTermMis
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
					END

				If  (DateDiff(dd, @TerminationDate,  @HireDate) >= 0 )
					BEGIN
						set @ReturnCode = 14
                					GoTo ReturnMessage
					END 
				If (@LeaveofAbsenceDate  is not null) and (@ReturnLOADate is not null)
					BEGIN										
						If  (DateDiff(dd, @TerminationDate,  @ReturnLOADate) >= 0 )
							BEGIN
								set @ReturnCode = 70
                							GoTo ReturnMessage
							END 
					END
				If  (@LTDReturnDate is not null)  and (DateDiff(dd, @TerminationDate,  @LTDReturnDate) >= 0 )
					BEGIN								
						set @ReturnCode = 71
                					GoTo ReturnMessage							
					END											
								If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END	
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END
		--active/Death
		If @eePersonStatusID = 2
			BEGIN
				If @DeathDate is  null
					BEGIN
						set @ReturnCode = 18
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @DeathDate, @HireDate) >= 0
					BEGIN
						set @ReturnCode = 19
                					GoTo ReturnMessage 
					END
				If  (DateDiff(dd,@DeathDate , Getdate()) < 0)
					BEGIN
						set @ReturnCode = 87
                					GoTo ReturnMessage
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
			END
		--active/Retirement
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				If @RetirementDate is  null
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END
				If   (DateDiff(dd, @RetirementDate,  @HireDate) >= 0)
					BEGIN
						set @ReturnCode = 72
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If   (DateDiff(dd, @RetirementDate, getDate()) < 0)
							BEGIN
								set @ReturnCode = 126
                							GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 3) and (DateDiff(day, getdate(), @RetirementDate) > @StRet)
							Begin
								set @NbOfDaysInFuture = @StRet
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
						else If (@eePersonStatusID = 9) and (DateDiff(day, getdate(), @RetirementDate) > @StRetwPay)
							Begin
								set @NbOfDaysInFuture = @StRetwPay
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END	
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END

				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
			END
		--active/-LTD
		If @eePersonStatusID = 17
			BEGIN
				If @LTDDate is  null
					BEGIN
						set @ReturnCode = 33
                					GoTo ReturnMessage 
					END
				If   (DateDiff(dd,  @LTDDate, @HireDate) >= 0)
					BEGIN
						set @ReturnCode = 35
                					GoTo ReturnMessage 
					END	
				If   (DateDiff(dd,  @LTDDate, getDate()) < 0)
					BEGIN
						set @ReturnCode = 127
                					GoTo ReturnMessage 
					END							
				If (@LTDReturnDate is not Null) and  (DateDiff(dd, @LTDReturnDate, @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END			
			END
		--Active/--Leave of absence
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
			BEGIN
				If @LeaveofAbsenceDate is  null
					BEGIN
						set @ReturnCode = 28
                					GoTo ReturnMessage 
					END
				If   (DateDiff(dd,  @LeaveofAbsenceDate, @HireDate) >= 0)
					BEGIN
						set @ReturnCode = 30
                					GoTo ReturnMessage 
					END
				If   (DateDiff(dd,  @LeaveofAbsenceDate, getDate()) < 0)
					BEGIN
						set @ReturnCode = 128
                					GoTo ReturnMessage 
					END
				If (@ReturnLOADate is not Null) and  (DateDiff(dd, @ReturnLOADate, @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						set @ReturnCode = 47
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDReturnDate is Null) and (@LTDReturnDate is not Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is Null)) or
				   ( (@Old_LTDReturnDate is not Null) and (@LTDReturnDate is not Null)) and (DateDiff(dd, @LTDReturnDate,  @Old_LTDReturnDate) <>0)
					BEGIN
						set @ReturnCode = 48
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END								
			END
		--Active/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN
				set @ReturnCode = 116
                			GoTo ReturnMessage 
			END
		--Active/Surviving Spouse
		--If @eePersonStatusID = 11 or @eePersonStatusID = 12
			--BEGIN
				--set @ReturnCode = 117
                			--GoTo ReturnMessage 
			--END
		--Active/Active
		If @eePersonStatusID = 14
			BEGIN
				If (@FutureEventsFlag > 0) 
					BEGIN
						IF (DateDiff(day, getdate(), @HireDate) > @StActive)
							BEGIN
								set @NbOfDaysInFuture = @StActive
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
				If @TerminationDate is not null
					BEGIN
						set @ReturnCode = 7
                					GoTo ReturnMessage 
					END	
				If @DeathDate is  not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If (@RetirementDate is not Null) and  (DateDiff(dd, @RetirementDate, @HireDate) <= 0)
					BEGIN
						set @ReturnCode = 9
                					GoTo ReturnMessage 
					END	
				If (@LastTerminationDate is not Null) and  (DateDiff(dd, @LastTerminationDate,  @HireDate) <= 0)
					BEGIN
						set @ReturnCode = 73
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and  (@LTDReturnDate is not Null) and  (DateDiff(dd, @LTDReturnDate,  @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage 
					END	
				If (@LeaveofAbsenceDate is not Null) and  (@ReturnLOADate is not Null) and  (DateDiff(dd, @ReturnLOADate,  @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage 
					END																			
			END
	END
--LTD
If @Old_eePersonStatusID = 17
	BEGIN
		--Termination
		If @eePersonStatusID = 1 or @eePersonStatusID = 5 or @eePersonStatusID = 13 or @eePersonStatusID = 15 or @eePersonStatusID = 16 
			BEGIN
				If @TerminationDate is  null
					BEGIN
						set @ReturnCode = 13
                					GoTo ReturnMessage 
					END
				If  (DateDiff(dd, @TerminationDate,  @HireDate) >= 0)
					BEGIN
						set @ReturnCode = 14
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If  (DateDiff(dd, @TerminationDate, getdate()) < 0)
							BEGIN
								set @ReturnCode = 125
                							GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 1) and (Datediff(day, getdate(), @TerminationDate) > @StTerm) 
							Begin
								set @NbOfDaysInFuture = @StTerm
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 5) and (Datediff(day, getdate(), @TerminationDate) > @StLayOff) 
							Begin
								set @NbOfDaysInFuture = @StLayOff
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 13) and (Datediff(day, getdate(), @TerminationDate) > @StTermwSev) 
							Begin
								set @NbOfDaysInFuture = @StTermwSev
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 15) and (Datediff(day, getdate(), @TerminationDate) > @StTermwPay) 
							Begin
								set @NbOfDaysInFuture = @StTermwPay
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
						Else If (@eePersonStatusID = 16) and (Datediff(day, getdate(), @TerminationDate) > @StTermMis) 
							Begin
								set @NbOfDaysInFuture = @StTermMis
								set @ShowNewDate = 1
								set @ReturnCode = 136
									GoTo ReturnMessage
							End
					END

				If (@Old_LTDDate is not Null) and  (DateDiff(dd, @TerminationDate,  @Old_LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 74
                					GoTo ReturnMessage 
					END
				If (@LTDReturnDate is not Null) and  (DateDiff(dd, @LTDReturnDate, @TerminationDate) < 0)
					BEGIN
						set @ReturnCode = 16
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END

				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
			END
		--LTD/Death
		If @eePersonStatusID = 2
			BEGIN
				If @DeathDate is  null
					BEGIN
						set @ReturnCode = 18
                					GoTo ReturnMessage 
					END
				If (@Old_LTDDate is not Null) and  (DateDiff(dd, @DeathDate,  @Old_LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 75
                					GoTo ReturnMessage 
					END
				If (DateDiff(dd,@DeathDate , Getdate()) < 0)
						BEGIN
							set @ReturnCode = 87
                						GoTo ReturnMessage
						END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If (@LTDReturnDate is not Null) and  (DateDiff(dd,  @LTDReturnDate,  @DeathDate) < 0)
					BEGIN
						set @ReturnCode = 22
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
			END
		--LTD/--Retirement
		If @eePersonStatusID = 3 or @eePersonStatusID = 9
			BEGIN
				If @RetirementDate is  null
					BEGIN
						set @ReturnCode = 24
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and  (DateDiff(dd, @RetirementDate,  @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 76
                					GoTo ReturnMessage 
					END
				If (@FutureEventsFlag = 0)
					BEGIN
						If (DateDiff(dd, @RetirementDate,  getdate()) < 0)
							BEGIN
								set @ReturnCode = 126
                					GoTo ReturnMessage 
							END
					END
				Else
					BEGIN
						If (@eePersonStatusID = 3) and (DateDiff(day, getdate(), @RetirementDate) > @StRet)
							Begin
								set @NbOfDaysInFuture = @StRet
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
						else If (@eePersonStatusID = 9) and (DateDiff(day, getdate(), @RetirementDate) > @StRetwPay)
							Begin
								set @NbOfDaysInFuture = @StRetwPay
								set @ShowNewDate = 1
								set @ReturnCode = 133
									GoTo ReturnMessage
							End
					END
				If (@LTDReturnDate is not Null) and  (DateDiff(dd,  @LTDReturnDate,  @RetirementDate) < 0)
					BEGIN
						set @ReturnCode = 26
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
			END
		--LTD/--LTD
		If @eePersonStatusID = 17
			BEGIN
				If @LTDDate is  null
					BEGIN
						set @ReturnCode = 33
                					GoTo ReturnMessage 
					END
				If (DateDiff(dd, @LTDDate,  getDate()) < 0)
					BEGIN
						set @ReturnCode = 127
                					GoTo ReturnMessage 
					END
				If ( (@Old_LTDDate is Null) and (@LTDDate is not Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is Null)) or
				   ( (@Old_LTDDate is not Null) and (@LTDDate is not Null)) and (DateDiff(dd, @LTDDate,  @Old_LTDDate) <>0)
					BEGIN
						If  (DateDiff(dd,  @LTDDate,  @HireDate) >= 0)
							BEGIN
								set @ReturnCode = 77
                							GoTo ReturnMessage 
							END
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If (@LTDReturnDate is not Null) and (@LTDDate is not Null) and  (DateDiff(dd,  @LTDReturnDate,  @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage 
					END
			END
		--LTD/Leave of Absence
		If @eePersonStatusID = 4 or @eePersonStatusID = 10 or @eePersonStatusID = 18 or @eePersonStatusID = 19 or @eePersonStatusID = 20
			BEGIN
				If @LeaveofAbsenceDate is  null
					BEGIN
						set @ReturnCode = 28
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and  (DateDiff(dd,  @LeaveofAbsenceDate,  @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 78
                					GoTo ReturnMessage 
					END
				If  (DateDiff(dd,  @LeaveofAbsenceDate,  getDate()) < 0)
					BEGIN
						set @ReturnCode = 128
                					GoTo ReturnMessage 
					END
				If (@ReturnLOADate is not Null) and (DateDiff(dd, @ReturnLOADate, @LeaveofAbsenceDate) >= 0)
					BEGIN
						set @ReturnCode = 11
                					GoTo ReturnMessage 
					END
				If (@LTDReturnDate is not Null) and (DateDiff(dd, @LTDReturnDate, @LeaveofAbsenceDate) < 0)
					BEGIN
						set @ReturnCode = 79
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END
				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
			END
		--LTD/Cobra
		If @eePersonStatusID = 6 or @eePersonStatusID = 7
			BEGIN
				set @ReturnCode = 118
                			GoTo ReturnMessage 
			END
		--LTD/Surviving Spouse
		If @eePersonStatusID = 11 or @eePersonStatusID = 12
			BEGIN
				set @ReturnCode = 119
                			GoTo ReturnMessage 
			END
		--LTD/--Active
		If @eePersonStatusID = 14
			BEGIN
				If @LTDReturnDate is  null
					BEGIN
						set @ReturnCode = 32
                					GoTo ReturnMessage 
					END
				If (@LTDDate is not Null) and (DateDiff(dd, @LTDReturnDate, @LTDDate) >= 0)
					BEGIN
						set @ReturnCode = 12
                					GoTo ReturnMessage 
					END
				If  (DateDiff(dd, @LTDReturnDate, getDate()) < 0)
					BEGIN
						set @ReturnCode = 132 -- CHanged from 129 to 132
                					GoTo ReturnMessage 
					END
				If  DateDiff(dd, @HireDate,  @Old_HireDate) <>0
					BEGIN
						set @ReturnCode = 58
                					GoTo ReturnMessage 
					END
				If ( (@Old_LeaveofAbsenceDate is Null) and (@LeaveofAbsenceDate is not Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is Null)) or
				   ( (@Old_LeaveofAbsenceDate is not Null) and (@LeaveofAbsenceDate is not Null)) and (DateDiff(dd, @LeaveofAbsenceDate,  @Old_LeaveofAbsenceDate) <>0)
					BEGIN
						set @ReturnCode = 45
                					GoTo ReturnMessage 
					END
				If ( (@Old_ReturnLOADate is Null) and (@ReturnLOADate is not Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is Null)) or
				   ( (@Old_ReturnLOADate is not Null) and (@ReturnLOADate is not Null)) and (DateDiff(dd, @ReturnLOADate,  @Old_ReturnLOADate) <>0)
					BEGIN
						set @ReturnCode = 46
                					GoTo ReturnMessage 
					END
				If ( (@Old_TerminationDate is Null) and (@TerminationDate is not Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is Null)) or
				   ( (@Old_TerminationDate is not Null) and (@TerminationDate is not Null)) and (DateDiff(dd, @TerminationDate,  @Old_TerminationDate) <>0)
					BEGIN
						set @ReturnCode = 41
                					GoTo ReturnMessage 
					END
				If ( (@Old_RetirementDate is Null) and (@RetirementDate is not Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is Null)) or
				   ( (@Old_RetirementDate is not Null) and (@RetirementDate is not Null)) and  (DateDiff(dd, @RetirementDate,  @Old_RetirementDate) <>0)
					BEGIN
						set @ReturnCode = 49
                					GoTo ReturnMessage 
					END

				If @DeathDate is not null
					BEGIN
						set @ReturnCode = 8
                					GoTo ReturnMessage 
					END
			END			
	END
set @ReturnCode = 0
GoTo ReturnMessage 		
ReturnMessage:
	If @ReturnCode is Null
		Select @ValidMessage = 'There is an Errror but Error Message not defined'
	Else 
		begin
			Select @ValidMessage = Message from eePersonValidationMessage where ErrorID = @ReturnCode

			If @ShowNewDate = 1
				begin
					Declare @newDate smalldatetime
					set @newDate = Dateadd(day, @NbOfDaysInFuture,getdate())
					Select @ValidMessage = @ValidMessage + ' ' + ltrim(datepart(month,@newDate))+ '/'+ ltrim(datepart(day,@newDate))+ '/'+ ltrim(datepart(year,@newDate))
				end
		end

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

