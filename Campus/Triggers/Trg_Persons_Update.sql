if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Persons_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Persons_Update]
GO
SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON 
GO

/*
Modification History-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Date		Modified By	Remarks
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
08/21/2002	sdarisipudi	Added CostProcessing Table insert; for update of HireDate, Location, ClassID, EmployeeDOB, PayCycle, ZipCode, State. AdjustedHireDate, eePersonStatusID fields
09/12/2002	sdarisipudi	Included new statuses 18,19,20 for person profile processing.
09/15/2003  kbeke       Changed to "Instead Of" trigger, so reduce updates to Persons table & to reduce nesting/calls to History trigger. ttweb 4930
                        Took all "update Persons ...." statements, use variables to hold values, update Persons table once at end. 
03/18/2004	sdarisipudi	Class change logic is validated after the status change for rehire issues #5307,#5273
06/24/2004	sdarisipudi	track the class change event during new hire event
02/22/2005	yogesh		changed the trigger to handle bulk updates
05/24/2005	subhash		changes included for Release 6.6 Proj #66-08
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/08/2008	BViall		Added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
08/11/2008	Subhash		Added New Column EmployeeID QC# 9001
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
*/

CREATE TRIGGER [Trg_Persons_Update] ON dbo.Persons 
INSTEAD OF UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN

		declare 	@PersonsId int, @LogonId int, @eePersonStatusID int, @eePersonStatusID_old int, @TerminationDate smalldatetime, 
        			@TerminationDate_old smalldatetime, @DeathDate smalldatetime, @HireDate smalldatetime, @HireDate_old smalldatetime,
        			@RetirementDate smalldatetime, @RetirementDate_old smalldatetime, @LeaveofAbsenceDate smalldatetime, @LeaveofAbsenceDate_old smalldatetime,
        			@LOAReturnDate smalldatetime, @LOAReturnDate_old smalldatetime, @AuditLogonID integer, @EmployersLocationID integer, @RehireOldBenfDays integer, 
        			@eeClassID integer, @ProductsID integer, @OptionsID integer,@ClassDate smalldatetime, @eeclassid_old int,
        			@eventid_old int, @eventid_new int,@EmailRequestID int, @zip_old varchar(10), @zip_new varchar(10), @state_new char(2),
        			@state_old char(2), @AddChangeFlag int,@PEmployersID int, @LocationChangeDate smalldatetime, @AddressChangeDate smalldatetime,
        			@LTDDate SmallDatetime, @DeathDate_Old smalldatetime,@LTDReturnDate smallDatetime , @Today smallDatetime,
        			@LTDDate_Old smalldatetime, @GracePeriod int, @LTDReturnDate_Old smalldatetime,@EMpLocID_Old int, @EvtMaxID int, @NHGracePeriod Int,
        			@FLogon int,@OldValue varchar(25), @NewValue varchar(25), @DOB smalldatetime, @DOB_Old smalldatetime, @PayCycleID int, @PayCycleID_Old int, 
				@AdjHD smalldatetime, @AdjHD_Old smalldatetime , @UpdSQL VarChar(1000),@DB_Inc varchar(20)

		declare 	@PreviouseeClassID int,@HoursWorkedPerWeek float(8), @PayCheckFreq int, @LastTerminationDate smalldatetime, @UserName varchar(50),
    				@ClassDate_old smalldatetime
		declare 	@OverrideZip_new varchar(10), @OverrideZip_old varchar(10), @OverrideState_new char(2), @OverrideState_old char(2),
				@OldAddress varchar(50), @NewAddress varchar(50)

		declare @RecordCount int
		declare @EventDate smalldatetime,@DisableLogonFlag tinyint,@ReceiveEmailFlag tinyint
		Declare @i int,@j int


		set TEXTSIZE 64000

		set nocount on
		Set @EventDate = Null
		Set @j = 1 
		Set @ToDay = convert(varchar(10),getdate(),101) -- Get System Date
		BEGIN

			Select @RecordCount = count(*) from Inserted

			Select @DB_Inc = IncCampusDatabaseName from eeDatabaseName
			if @RecordCount = 1
				begin
					--Select Value for inserted record
					select	@PersonsID=PersonsID, @PEmployersID = employersid, @EmployersLocationID=EmployersLocationID, 
							@DOB = DateOfBirth, @state_new=State, @zip_new=Zip,@eeClassID=eeClassID, @PreviouseeClassID = PreviouseeClassID, 
							@eePersonStatusID=eePersonStatusID, @PayCycleID = PayCycleID,@HireDate=HireDate, @LocationChangeDate = LocationChangeDate,
							@AddressChangeDate = AddressChangeDate, @AdjHD = AdjustedHireDate,@TerminationDate =TerminationDate,
							@LastTerminationDate = LastTerminationDate, @RetirementDate=RetirementDate, @LeaveofAbsenceDate=LeaveofAbsenceDate, 
							@LOAReturnDate = LeaveofAbsenceReturnDate, @LTDDate = LTDDate, @LTDReturnDate = LTDReturnDate, @DeathDate=DeathDate, 
							@ClassDate=ClassDate, @UserName = UserName, @LogonID=LogonID, @AuditLogonID=AuditLogonID,
							@OverrideZip_new = OverrideZip, @OverrideState_new = OverrideState
					from inserted

					--Select Value for Deleted Record
					select	@eePersonStatusID_old = eePersonStatusId, @HireDate_old=HireDate, @LeaveofAbsenceDate_old=LeaveOfAbsenceDate, 
							@RetirementDate_old=RetirementDate, @eeclassid_old=eeClassID, @TerminationDate_old=TerminationDate, 
							@LOAReturnDate_old=LeaveofAbsenceReturnDate, @zip_old=Zip, @state_old=State, @DeathDate_Old = DeathDate,
							@LTDDate_Old = LTDDate, @LTDReturnDate_Old = LTDReturnDate, @EmpLocID_Old = EmployersLocationID, 
							@DOB_old = DateOfBirth, @PayCycleID_Old = PayCycleID, @AdjHD_Old = AdjustedHireDate, @ClassDate_old = ClassDate, 
							@OverrideZip_old = OverrideZip, @OverrideState_old = OverrideState
						from deleted
					
					goto Trigger_Processing
				end
			Else
				begin

					select	PersonsID,i.employersid,EmployersLocationID, 
							DateOfBirth,State,Zip,eeClassID,PreviouseeClassID, 
							eePersonStatusID,PayCycleID,HireDate,LocationChangeDate,
							AddressChangeDate,AdjustedHireDate,TerminationDate,
							LastTerminationDate,RetirementDate,LeaveofAbsenceDate, 
							LeaveofAbsenceReturnDate,LTDDate,LTDReturnDate,DeathDate, 
							ClassDate,UserName,LogonID,i.AuditLogonID,
							OverrideZip, OverrideState, 
							identity(int,1,1) as ProcessID
					into #tmpPersons_AfterUpdate_Inserted
					from inserted i

					--Select Value for Deleted Record
					select	eePersonStatusId,HireDate,LeaveOfAbsenceDate, 
							RetirementDate,eeClassID,TerminationDate, 
							LeaveofAbsenceReturnDate,Zip,State,DeathDate,
							LTDDate, LTDReturnDate,EmployersLocationID, 
							DateOfBirth,PayCycleID,AdjustedHireDate,ClassDate,
							OverrideZip, OverrideState, 
							identity(int,1,1) as ProcessID
					into #tmpPersons_AfterUpdate_Deleted
					from deleted

					Select @i = count(*) from #tmpPersons_AfterUpdate_Inserted

					while @j <= @i
						begin

							select	@PersonsID=PersonsID, @PEmployersID = employersid, @EmployersLocationID=EmployersLocationID, 
									@DOB = DateOfBirth, @state_new=State, @zip_new=left(Zip,5),@eeClassID=eeClassID, @PreviouseeClassID = PreviouseeClassID, 
									@eePersonStatusID=eePersonStatusID, @PayCycleID = PayCycleID,@HireDate=HireDate, @LocationChangeDate = LocationChangeDate,
									@AddressChangeDate = AddressChangeDate, @AdjHD = AdjustedHireDate,@TerminationDate =TerminationDate,
									@LastTerminationDate = LastTerminationDate, @RetirementDate=RetirementDate, @LeaveofAbsenceDate=LeaveofAbsenceDate, 
									@LOAReturnDate = LeaveofAbsenceReturnDate, @LTDDate = LTDDate, @LTDReturnDate = LTDReturnDate, @DeathDate=DeathDate, 
									@ClassDate=ClassDate, @UserName = UserName, @LogonID=LogonID,
									@AuditLogonID=AuditLogonID, @OverrideZip_new = left(OverrideZip,5), @OverrideState_new = OverrideState
							from #tmpPersons_AfterUpdate_Inserted where ProcessID = @j

							--Select Value for Deleted Record
							select	@eePersonStatusID_old = eePersonStatusId, @HireDate_old=HireDate, @LeaveofAbsenceDate_old=LeaveOfAbsenceDate, 
									@RetirementDate_old=RetirementDate, @eeclassid_old=eeClassID, @TerminationDate_old=TerminationDate, 
									@LOAReturnDate_old=LeaveofAbsenceReturnDate, @zip_old=left(Zip,5), @state_old=State, @DeathDate_Old = DeathDate,
									@LTDDate_Old = LTDDate, @LTDReturnDate_Old = LTDReturnDate, @EmpLocID_Old = EmployersLocationID, 
									@DOB_old = DateOfBirth, @PayCycleID_Old = PayCycleID, @AdjHD_Old = AdjustedHireDate, @ClassDate_old = ClassDate,
									@OverrideZip_old = left(OverrideZip,5), @OverrideState_old = OverrideState
							from #tmpPersons_AfterUpdate_Deleted Where ProcessID = @j
							
							goto Trigger_Processing
						
		RecordLoop:				
							Set @j = @j + 1				
						end
					Drop table #tmpPersons_AfterUpdate_Deleted
					Drop table #tmpPersons_AfterUpdate_Inserted
					goto EndResult
				end


		Trigger_Processing:
			begin

				--Get related eeEventID for old person status
				select @eventid_old = e.eeEventsID
				from eeEvents e, eePersonStatus s
				where s.eePersonStatusID = @eePersonStatusID_old
				and e.EventName = 'Status to ' + s.Description

				--Get related eeEventID for New person status
				select @eventid_new = e.eeEventsID
				from eeEvents e, eePersonStatus s
				where s.eePersonStatusID = @eePersonStatusID
				and e.EventName = 'Status to ' + s.Description

				Select	@DisableLogonFlag = DisableLogonFlag, @ReceiveEmailFlag = ReceiveEmailFlag
					from EmployerPersonStatus where EmployersID = @PEmployersID and eePersonStatusID = @eePersonStatusID

				-- If there is no change in person status
				if (@eePersonStatusID_old = @eePersonStatusID)
					Begin
						If @eePersonStatusID in (1,5,13,15,16) and Datediff(day,@TerminationDate_Old, @TerminationDate) <> 0 -- Termination
							Set @EventDate = @TerminationDate
						else if @eePersonStatusID = 2 and Datediff(day, @DeathDate_old,@DeathDate) <> 0 -- Death
							Set @EventDate = @DeathDate
						else if @eePersonStatusID in (3,9) and Datediff(day, @RetirementDate_old, @RetirementDate) <> 0 -- Retirement
							Set @EventDate = @RetirementDate
						else if @eePersonStatusID in (4,10,18,19,20) and Datediff(day, @LeaveofAbsenceDate_old, @LeaveofAbsenceDate) <> 0-- SD, Leave of Absence
							Set @EventDate = @LeaveofAbsenceDate
						else if @eePersonStatusID in (17) and Datediff(day, @LTDDate_Old, @LTDDate) <> 0 -- Long Term Disability
							Set @EventDate = @LTDDate
						-- Person status 6,7,8,11,12 Campus 4.0 is not taking care.
					End
				else if (@eePersonStatusID_old <> @eePersonStatusID)
					begin
						if @eePersonStatusID_old = 14 -- Old Status is ACTIVE***************************
							begin
								if (@eePersonStatusID in (1,5,13,15,16) ) -- New  Status is TERMINATION =====!!!
									Set @EventDate = @TerminationDate
								else if (@eePersonStatusID in (2)) -- New Status is DEATH =====!!!
									Set @EventDate = @DeathDate
								else if (@eePersonStatusID in (3,9)) -- New Status is RETIREMENT =====!!!
									Set @EventDate = @RetirementDate
								else if (@eePersonStatusID in (4,10,18,19,20)) -- New Status is LEAVE OF ABSENCE =====!!! SD
									Set @EventDate = @LeaveofAbsenceDate
								else if (@eePersonStatusID in (17)) -- New Status is LONG TERM DISABILITY =====!!!
									Set @EventDate = @LTDDate
							end 
						else if @eePersonStatusID_old in (1,5,13,15,16) -- Old Status is Termination ***************************
							begin
								if (@eePersonStatusID in (1,5,13,15,16) ) and (Datediff(day,@TerminationDate_old, @TerminationDate) <> 0)  --  New Status is TERMINATION =====!!!
									Set @EventDate = @TerminationDate
								else if (@eePersonStatusID in (14) ) --  New Status is ACTIVE =====!!!
									begin
										Set @EventDate = @HireDate
										-- Move Termination Date to Last Termination date if New Hire date <> Old Hire Date
										--Update Persons Set LastTerminationDate = @TerminationDate_old where PersonsID = @PersonsID
										If DateDiff(day,@HireDate_Old, @HireDate) <> 0 
											set @LastTerminationDate = @TerminationDate_old
									end
								else if (@eePersonStatusID in (2)) -- New Status is DEATH =====!!!
									Set @EventDate = @DeathDate
								else if (@eePersonStatusID in (3,9)) -- New Status is RETIREMENT =====!!!
									Set @EventDate = @RetirementDate
							end 
						else if @eePersonStatusID_old = 2 -- Old Status is DEATH ***************************
							begin
								if (@eePersonStatusID in (14))  and (DateDiff(day, @HireDate_old, @HireDate) = 0)-- New Status is ACTIVE =====!!!
									Set @EventDate = @HireDate
							end
						else if @eePersonStatusID_old in (3,9) -- Old Status is RETIREMENT ***************************
							begin
								if (@eePersonStatusID in (2)) -- New Status is DEATH =====!!!
									Set @EventDate = @DeathDate
								else if (@eePersonStatusID in (3,9)) -- New Status is RETIREMENT =====!!!
									Set @EventDate = @RetirementDate
								else if (@eePersonStatusID in (14)) -- New Status is Active =====!!!
									Set @EventDate = @HireDate
							end	
						else if @eePersonStatusID_old in (4,10,18,19,20)  -- Old Status is LEAVE OF ABSENCE *************************** SD
							begin
								if (@eePersonStatusID in (1,5,13,15,16) ) --  New Status is TERMINATION =====!!!
									Set @EventDate = @TerminationDate
								else if (@eePersonStatusID in (2)) -- New Status is DEATH =====!!!
									Set @EventDate = @DeathDate
								else if (@eePersonStatusID in (3,9)) -- New Status is RETIREMENT =====!!!
									Set @EventDate = @RetirementDate
								else if (@eePersonStatusID in (4,10,18,19,20)) -- New Status is LEAVE OF ABSENCE =====!!! SD
									Set @EventDate = @LeaveofAbsenceDate
								else if (@eePersonStatusID in (17)) -- New Status is LONG TERM DISABILITY =====!!!
									Set @EventDate= @LTDDate
								else if (@eePersonStatusID in (14)) -- New Status is Active =====!!!
									Set @EventDate = @LOAReturnDate
							end
						else if @eePersonStatusID_old in (17)  -- Old Status is LONG TERM DISABILITY ***************************
							begin
								if (@eePersonStatusID in (1,5,13,15,16) ) --  New Status is TERMINATION =====!!!
									Set @EventDate = @TerminationDate
								else if (@eePersonStatusID in (2)) -- New Status is DEATH =====!!!
									Set @EventDate = @DeathDate
								else if (@eePersonStatusID in (3,9)) -- New Status is RETIREMENT =====!!!
									Set @EventDate = @RetirementDate
								else if (@eePersonStatusID in (4,10,18,19,20)) -- New Status is LEAVE OF ABSENCE =====!!! SD
									Set @EventDate = @LeaveofAbsenceDate
								else if (@eePersonStatusID in (17)) -- New Status is LONG TERM DISABILITY =====!!!
									Set @EventDate = @LTDDate
								else if (@eePersonStatusID in (14)) -- New Status is Active =====!!!
									Set @EventDate = @LTDReturnDate
							end

						else if @eePersonStatusID_old in (6) -- Old Status is Terminated-COBRA
							begin
								if (@eePersonStatusID in (14)) -- New Status is ACTIVE
									Set @EventDate = @HireDate
								else if (@eePersonStatusID in (2)) -- New Status is DEATH
									Set @EventDate = @DeathDate
							end
					end	

				if @EventDate is NOT NULL
					begin
						--Exec dbo.Stp_P_PersonProfileInsert @PersonsID, @PEmployersID, @eventid_new, @eePersonStatusID_old, @eePersonStatusID, @EventDate, @AuditLogonID
						Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
						Values( @PersonsID, @PEmployersID, @eventid_new, @eePersonStatusID_old, @eePersonStatusID, @EventDate, 0,
						@AuditLogonID)
					end

				-- Class Change *****************************************************************************************************************************************************************************
				if (@eeclassid_old <> @eeClassID) -- Track Class Change
					begin
						Exec dbo.Stp_P_PersonProfileInsert @PersonsID, @PEmployersID, 22, @eeClassID_old, @eeClassID, @ClassDate, @AuditLogonID
						select @PreviouseeClassID = @eeClassID_Old
					end  

				-- location change
				if (@EmpLocID_Old <> @EmployersLocationID)
						Exec dbo.Stp_P_PersonProfileInsert @PersonsID, @PEmployersID, 60, @EmpLocID_Old, @EmployersLocationID, @LocationChangeDate, @AuditLogonID

				-- address change
				if (@state_old <> @state_new) OR (@zip_old <> @zip_new) OR (@OverrideState_old <> @OverrideState_new) OR (@OverrideZip_old <> @OverrideZip_new)
					begin
						Set @OldAddress = @state_old + '_' + @zip_old + '_' + isnull(@OverrideState_old,0) + '_' + isnull(@OverrideZip_old,0) + '_' + cast(@EmpLocID_Old as varchar)
						Set @NewAddress = @state_new + '_' + @zip_new + '_' + isnull(@OverrideState_new,0) + '_' + isnull(@OverrideZip_new,0) + '_' + cast(@EmployersLocationID as varchar)

						Exec dbo.Stp_P_PersonProfileInsert @PersonsID, @PEmployersID, 24, @OldAddress, @NewAddress, @AddressChangeDate, @AuditLogonID

					end

				-- Update of LTD Return Date and LOA return Date *****************************************************************************************************************************************************
				If @eePersonStatusID in (1,5,13,15,16)
					Begin
						--Select '1'
						If (@LTDDate is not Null and @LTDReturnDate is null)
							set @LTDReturnDate = @TerminationDate
						if (@LeaveofAbsenceDate is not null and @LOAReturnDate is Null)
							Set @LOAReturnDate = @TerminationDate
					End
				Else if @eePersonStatusID in (3,9)
					Begin
						If (@LTDDate is not Null and @LTDReturnDate is null)
							set @LTDReturnDate = @RetirementDate
						If @LeaveofAbsenceDate is not null and @LOAReturnDate is Null
							set @LOAReturnDate = @RetirementDate
					End
				Else if @eePersonStatusID in (2)
					Begin
						If @LTDDate is not Null and @LTDReturnDate is null
							select @LTDReturnDate = @DeathDate
						If @LeaveofAbsenceDate is not null and @LOAReturnDate is Null
							select @LOAReturnDate = @DeathDate
					End
				Else if @eePersonStatusID in (4,10,18,19,20)
					Begin
						If @LTDDate is not Null and @LTDReturnDate is null
							set @LTDReturnDate = @LeaveofAbsenceDate
					End
				Else if @eePersonStatusID in (17)
					Begin
						If @LeaveofAbsenceDate is not null and @LOAReturnDate is Null
							set @LOAReturnDate = @LTDDate
					End
				
				-- Need to discuss this condition while processing Updates on the logon table -- YOGESH -- 2/22/2005
				If @DisableLogonFlag = 0-- Disable Logon)
					Begin
						Set @UpdSQL = 'Update ' + ltrim(@DB_Inc) + '.dbo.Logon set FirstLogon = 2, AuditLogonID = ' + ltrim(@AuditLogonID) + ' where LogonID = ' + ltrim(@LogonID) + ' and FirstLogon in (0,1)'
						exec (@UpdSQL)
				--	Select '15'
					End
				Else If @DisableLogonFlag = 1 -- Enable Logon
					Begin
						-- Activate the Logon for person if logon is inactive.
						Set @UpdSQL = 'Update ' + ltrim(@DB_Inc) + '.dbo.Logon set FirstLogon = 0, AuditLogonID = ' + ltrim(@AuditLogonID) + ' where LogonID = ' + ltrim(@LogonID) + ' and FirstLogon = 2'
						exec (@UpdSQL)
				--	Select '16'
					End

				-- Update CostProcessing Table for any of the following fields change	08/21/2002 - SD
				-- eeCostFieldID in (1,2,3,4,6,7,8,9,10) 
				if (update (HireDate)) -- eeCostFieldID = 1
					begin
						select @OldValue = cast(@HireDate_old as varchar(25)) , @NewValue = cast(@HireDate as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 1, @OldValue, @NewValue 
					end
				if (update (EmployersLocationID)) -- eeCostFieldID = 2
					begin
						select @OldValue = cast(@EmpLocID_Old as varchar(25)) , @NewValue = cast(@EmployersLocationID as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 2, @OldValue, @NewValue 
					end
				if (update (eeClassID)) -- eeCostFieldID = 3
					begin
						select @OldValue = cast(@eeclassid_old as varchar(25)) , @NewValue = cast(@eeClassID as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 3, @OldValue, @NewValue 
					end
				if (update (DateOfBirth)) -- eeCostFieldID = 4
					begin
						select @OldValue = cast(@DOB_old as varchar(25)) , @NewValue = cast(@DOB as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 4, @OldValue, @NewValue 
					end
				if (update (PayCycleID)) -- eeCostFieldID = 6
					begin
						select @OldValue = cast(@PayCycleID_Old as varchar(25)) , @NewValue = cast(@PayCycleID as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 6, @OldValue, @NewValue 
					end
				if (update (Zip)) -- eeCostFieldID = 7
					begin
						select @OldValue = @zip_old, @NewValue = @zip_new
						exec Stp_Change @PersonsID, @PEmployersID, 7, @OldValue, @NewValue 
					end
				if (update (State)) -- eeCostFieldID = 8
					begin
						select @OldValue = @state_old, @NewValue = @state_new
						exec Stp_Change @PersonsID, @PEmployersID, 8, @OldValue, @NewValue 
					end
				if (update (AdjustedHireDate)) -- eeCostFieldID = 9
					begin
						select @OldValue = cast(@AdjHD_Old as varchar(25)) , @NewValue = cast(@AdjHD as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 9, @OldValue, @NewValue 
					end
				/* -- TD #3987
				if (update (eePersonStatusID)) -- eeCostFieldID = 10
					begin
						select @OldValue = cast(@eePersonStatusID_old as varchar(25)) , @NewValue = cast(@eePersonStatusID as varchar(25))
						exec Stp_Change @PersonsID, @PEmployersID, 10, @OldValue, @NewValue 
					end
				*/

					-- Update the Persons table
					update Persons
					set EmployersID = i.EmployersID, 
					EmployersLocationID = @EmployersLocationID, 
					eeSalutationID = i.eeSalutationID, 
					FirstName = i.FirstName, 
					MiddleName = i.MiddleName, 
					LastName = i.LastName, 
					NameSuffix = i.NameSuffix, 
					eeGenderID = i.eeGenderID, 
					SSN = i.SSN, 
					TaxID = i.TaxID, 
					DateOfBirth = @DOB, 
					BirthState = i.BirthState, 
					eeMaritalStatusID = i.eeMaritalStatusID, 
					Title = i.Title, 
					Department = i.Department, 
					Address = i.Address, 
					Address2 = i.Address2, 
					City = i.City, 
					State = i.State, 
					Zip = i.Zip, 
					County = i.County, 
					Country = i.Country, 
					HomePhone = i.HomePhone, 
					WorkPhone = i.WorkPhone, 
					CellularPhone = i.CellularPhone, 
					Fax = i.Fax, 
					Email = i.Email, 
					OccupationCode = i.OccupationCode, 
					OverrideEligibilityFlag = i.OverrideEligibilityFlag, 
					OverrideZip = i.OverrideZip, 
					OverrideState = i.OverrideState, 
					HandicapStatus = i.HandicapStatus, 
					eeClassID = @eeClassID, 
					PreviouseeClassID = @PreviouseeCLassID, 
					eePersonStatusID = @eePersonStatusID, 
					PayCycleID = @PayCycleID, 
					HoursWorkedPerWeek = i.HoursWorkedPerWeek, 
					PayCheckFreq = i.PayCheckFreq, 
					HireDate = @HireDate, 
					LocationChangeDate = @LocationCHangeDate, 
					AddressChangeDate = @AddressChangeDate, 
					AdjustedHireDate = @ADJHD, 
					TerminationDate = @TerminationDate, 
					LastTerminationDate = @LastTerminationDate, 
					RetirementDate = @RetirementDate, 
					LeaveOfAbsenceDate = @LeaveOfAbsenceDate, 
					LeaveOfAbsenceReturnDate = @LOAReturnDate, 
					LTDDate = @LTDDate, 
					LTDReturnDate = @LTDReturnDate, 
					DeathDate = @DeathDate, 
					ClassDate = @ClassDate, 
					UserName = @UserName, 
					LogonID = @LogonID, 
					EmployerKey = i.EmployerKey, 
					LeaveOfAbsenceReason = i.LeaveOfAbsenceReason, 
					TerminationReason = i.TerminationReason, 
					MedicareABeginDate = i.MedicareABeginDate, 
					MedicareAEndDate = i.MedicareAEndDate, 
					MedicareBBeginDate = i.MedicareBBeginDate, 
					MedicareBEndDate = i.MedicareBEndDate, 
					MedicareNumber = i.MedicareNumber, 
					MedicareReason = i.MedicareReason, 
					HCEFlag = i.HCEFlag, 
					SSNFlag = i.SSNFlag, 
					IVRPin = i.IVRPin, 
					EmployeeID = i.EmployeeID,
					DataChangeDate = i.DataChangeDate, 
					AuditLogonID = @AuditLogonID
				from inserted i 
					where 	Persons.PersonsID = i.PersonsID and
						i.PersonsID = @PersonsID
				   
				   if @RecordCount > 1
		   			goto RecordLoop
			end

		EndResult:
		END
	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update p
		Set EmployersID					= i.EmployersID, 
			EmployersLocationID			= i.EmployersLocationID, 
			eeSalutationID				= i.eeSalutationID, 
			FirstName					= i.FirstName, 
			MiddleName					= i.MiddleName, 
			LastName					= i.LastName, 
			NameSuffix					= i.NameSuffix, 
			eeGenderID					= i.eeGenderID, 
			SSN							= i.SSN, 
			TaxID						= i.TaxID, 
			DateOfBirth					= i.DateOfBirth, 
			BirthState					= i.BirthState, 
			eeMaritalStatusID			= i.eeMaritalStatusID, 
			Title						= i.Title, 
			Department					= i.Department, 
			Address						= i.Address, 
			Address2					= i.Address2, 
			City						= i.City, 
			State						= i.State, 
			Zip							= i.Zip, 
			County						= i.County, 
			Country						= i.Country, 
			HomePhone					= i.HomePhone, 
			WorkPhone					= i.WorkPhone, 
			CellularPhone				= i.CellularPhone, 
			Fax							= i.Fax, 
			Email						= i.Email, 
			OccupationCode				= i.OccupationCode, 
			OverrideEligibilityFlag		= i.OverrideEligibilityFlag, 
			OverrideZip					= i.OverrideZip, 
			OverrideState				= i.OverrideState, 
			HandicapStatus				= i.HandicapStatus, 
			eeClassID					= i.eeClassID, 
			PreviouseeClassID			= i.PreviouseeCLassID, 
			eePersonStatusID			= i.eePersonStatusID, 
			PayCycleID					= i.PayCycleID, 
			HoursWorkedPerWeek			= i.HoursWorkedPerWeek, 
			PayCheckFreq				= i.PayCheckFreq, 
			HireDate					= i.HireDate, 
			LocationChangeDate			= i.LocationCHangeDate, 
			AddressChangeDate			= i.AddressChangeDate, 
			AdjustedHireDate			= i.AdjustedHireDate, 
			TerminationDate				= i.TerminationDate, 
			LastTerminationDate			= i.LastTerminationDate, 
			RetirementDate				= i.RetirementDate, 
			LeaveOfAbsenceDate			= i.LeaveOfAbsenceDate, 
			LeaveOfAbsenceReturnDate	= i.LeaveOfAbsenceReturnDate, 
			LTDDate						= i.LTDDate, 
			LTDReturnDate				= i.LTDReturnDate, 
			DeathDate					= i.DeathDate, 
			ClassDate					= i.ClassDate, 
			UserName					= i.UserName, 
			LogonID						= i.LogonID, 
			EmployerKey					= i.EmployerKey, 
			LeaveOfAbsenceReason		= i.LeaveOfAbsenceReason, 
			TerminationReason			= i.TerminationReason, 
			MedicareABeginDate			= i.MedicareABeginDate, 
			MedicareAEndDate			= i.MedicareAEndDate, 
			MedicareBBeginDate			= i.MedicareBBeginDate, 
			MedicareBEndDate			= i.MedicareBEndDate, 
			MedicareNumber				= i.MedicareNumber, 
			MedicareReason				= i.MedicareReason, 
			HCEFlag						= i.HCEFlag, 
			SSNFlag						= i.SSNFlag, 
			IVRPin						= i.IVRPin, 
			EmployeeID					= i.EmployeeID,
			DataChangeDate				= i.DataChangeDate, 
			AuditLogonID				= i.AuditLogonID
		From Persons p
		Inner Join Inserted i
			On	p.PersonsID = i.PersonsID
	END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

