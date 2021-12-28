if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_PersonProfileInsert]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_PersonProfileInsert]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_P_PersonProfileInsert
@intPersonsID int,
@intEmployersID int,
@inteeEventsID int,
@vOldValue varchar(50),
@vNewValue varchar(50),
@dtEventDate smalldatetime,
@intAuditLogonID int
AS

/********************************************************************************
FOR:		Process Person Profile Record Insert
CAMPUS VERSION: [6.6]
DATE CREATED:	[6/10/2005]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

--select * from personprofileprocessing where 0=1
Declare @RecordID int, @OldValue varchar(50), @NewValue varchar(50), @EventDate smalldatetime
Declare @tempProcessFlag int, @CntSalChange int, @SalTypeID int, @CostProcessingRecordID int, @CPOldValue decimal(18,2), @CPNewValue decimal(18,2), @j int, @Today smalldatetime

Set @j = 1
Set @ToDay = convert(varchar(10),getdate(),101)

If ((@inteeEventsID > 35 and @inteeEventsID < 54) or (@inteeEventsID in (62,63,64)))
	Begin
		Select 	@RecordID = RecordID, @OldValue = OldValue, @NewValue = NewValue, @EventDate = EventDate 
		from 	PersonProfileProcessing 
		Where 	PersonsID = @intPersonsID And ProcessFlag = 0
			And ((eeEventsID > 35 and eeEventsID < 54) or  (eeEventsID in (62,63,64)))
		If @RecordID > 0 -- Previously unprocessed record exists
			Begin
				-- Do not process previously unprocessed record, flag to 1 (processed)
				Update 	PersonProfileProcessing
				Set 	ProcessFlag = 1
				Where 	RecordID = @RecordID
/*
				If @OldValue = @vNewValue 
					Begin
						If Datediff(day,@EventDate,@dtEventDate) = 0 -- back to the previous status & date, insert as processed record
							Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
							Values( @intPersonsID, @intEmployersID, @inteeEventsID, @vOldValue, @vNewValue, @dtEventDate, 1, @intAuditLogonID)
						Else
							Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
							Values( @intPersonsID, @intEmployersID, @inteeEventsID, @OldValue, @vNewValue, @dtEventDate, 0, @intAuditLogonID)
					End
				Else
*/
--					Begin
						Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
						Values( @intPersonsID, @intEmployersID, @inteeEventsID, @OldValue, @vNewValue, @dtEventDate, 0, @intAuditLogonID)
--					End
			End
		Else
			Begin
				Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
				Values( @intPersonsID, @intEmployersID, @inteeEventsID, @vOldValue, @vNewValue, @dtEventDate, 0, @intAuditLogonID)
			End

	End
Else if @inteeEventsID in (22,60,24)
	Begin
		Select 	@RecordID = RecordID, @OldValue = OldValue, @NewValue = NewValue 
		from 	PersonProfileProcessing 
		Where 	PersonsID = @intPersonsID And ProcessFlag = 0
			And eeEventsID = @inteeEventsID
		If @RecordID > 0 -- Previously unprocessed record exists
			Begin
				-- Do not process previously unprocessed record, flag to 1 (processed)
				Update 	PersonProfileProcessing
				Set 	ProcessFlag = 1
				Where 	RecordID = @RecordID

				If @OldValue = @vNewValue -- back to the previous class, insert as processed record
					Begin
						Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
						Values( @intPersonsID, @intEmployersID, @inteeEventsID, @vOldValue, @vNewValue, @dtEventDate, 1, @intAuditLogonID)
					End
				Else -- insert OldValue = previous record OldValue for processing
					Begin
						Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
						Values( @intPersonsID, @intEmployersID, @inteeEventsID, @OldValue, @vNewValue, @dtEventDate, 0, @intAuditLogonID)
					End
			End
		Else
			Begin
				Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
				Values( @intPersonsID, @intEmployersID, @inteeEventsID, @vOldValue, @vNewValue, @dtEventDate, 0, @intAuditLogonID)
			End

	End
Else if @inteeEventsID = 84
	Begin
		Select 	@RecordID = RecordID from PersonProfileProcessing 
		Where 	PersonsID = @intPersonsID And ProcessFlag = 0
			And eeEventsID = 84
		If @RecordID > 0
			Begin
				Set @tempProcessFlag = 1

				Select 	@CntSalChange = Count(*) 
				From 	#SalaryValuesPPPInsert
				Where	PersonsID = @intPersonsID

				While @j <= @CntSalChange
					Begin
						Select 	@SalTypeID = SalaryTypeID, @vOldValue = OldValue, @vNewValue = NewValue
						From 	#SalaryValuesPPPInsert
						Where 	PersonsID = @intPersonsID
							And ProcessOrder = @j

						Select 	Top 1 @CostProcessingRecordID = CostProcessingRecordID, @CPOldValue = OldValue, @CPNewValue = NewValue
						From 	CostProcessing
						Where	PersonsID = @intPersonsID And StatusFlag in (0,5)
							And DateDiff(day,DataChangeDate,@Today) = 0
							And eeCostFieldID = @SalTypeID

						If @CostProcessingRecordID > 0
							Begin
								If @CPOldValue <> @vNewValue And @tempProcessFlag = 1
									Begin
										Set @tempProcessFlag = 0 -- process salary change
										break
									End
							End

						Set @j = @j + 1
					End
				
				-- Do not process previously unprocessed record, flag to 1 (processed)
				Update 	PersonProfileProcessing
				Set 	ProcessFlag = 1
				Where 	RecordID = @RecordID

				If @tempProcessFlag = 0
					begin
						Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
						Values( @intPersonsID, @intEmployersID, 84, 0, 0, @Today, 0, @intAuditLogonID)
					end
			End
		Else
			Begin
				Insert Into PersonProfileProcessing (PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
				Values( @intPersonsID, @intEmployersID, 84, 0, 0, @Today, 0, @intAuditLogonID)
			End

	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


