if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_NextYearSalaries_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_NextYearSalaries_Update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER [Trg_NextYearSalaries_Update] ON [dbo].[NextYearSalaries] 
FOR UPDATE

AS

/*
Modification History-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Date		Modified By	Remarks
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
08/21/2003	sdarisipudi	Created for CostProcssing Table Update
09/13/2004	CKnight		TD #1574 - Mass updates not creating rows in CostProcessing table.  
				Added a cursor when there is more than 1 row in inserted.
05/05/2005	yogesh		changed all the float variables to decimal(18,4)
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
08/01/2008	BViall		Added DELETE FROM NextYearDefaultAllocationProcessed statement to StandardProcessing section (TD #8889)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsID int,	 @EmployersID int, @Salary1Value decimal(18,4), @Salary2Value decimal(18,4), @Salary3Value decimal(18,4), @Salary4Value decimal(18,4), @Salary5Value decimal(18,4), @Salary6Value	decimal(18,4), @Salary7Value decimal(18,4),
	@Salary1Value_Old decimal(18,4), @Salary2Value_Old decimal(18,4), @Salary3Value_Old decimal(18,4), @Salary4Value_Old decimal(18,4), @Salary5Value_Old decimal(18,4), @Salary6Value_Old	decimal(18,4), @Salary7Value_Old decimal(18,4), 
	@OldValue varchar(25), @NewValue varchar(25) , @PayCycleID int , @PayCycleID_Old int,
	@RecordCount int


Select @RecordCount  = count(*) from Inserted

If (@RecordCount > 1)
	BEGIN
		Declare curNYSV Cursor Fast_Forward For
			Select 	PersonsID,Salary1Value,Salary2Value,Salary3Value,Salary4Value,Salary5Value,Salary6Value,
				Salary7Value,PayCycleID,EmployersID
			From inserted

		Open curNYSV

		Fetch Next From curNYSV Into @PersonsID,@Salary1Value,@Salary2Value,@Salary3Value,
			@Salary4Value,@Salary5Value,@Salary6Value,@Salary7Value,@PayCycleID,@EmployersID

		While @@Fetch_Status = 0
			BEGIN		
				
				Select @Salary1Value_Old = Salary1Value, @Salary2Value_Old = Salary2Value, @Salary3Value_Old = Salary3Value, 	@Salary4Value_Old = Salary4Value, 
					@Salary5Value_Old = Salary5Value, @Salary6Value_Old = Salary6Value, @Salary7Value_Old = Salary7Value , @PayCycleID_Old = PayCycleID
				From Deleted
				Where PersonsID = @PersonsID
				
				-- Start Processing the current record
				goto StandardProcessing

CursorProcessing:				
				Fetch Next From curNYSV Into @PersonsID,@Salary1Value,@Salary2Value,@Salary3Value,
					@Salary4Value,@Salary5Value,@Salary6Value,@Salary7Value,@PayCycleID,@EmployersID
			END
		-- All records processed  closing cursor and exiting the trigger
		Close curNYSV
		Deallocate curNYSV
		goto EndResult
	END
Else
	BEGIN
		
		Select @PersonsID = PersonsID,	@Salary1Value = Salary1Value, @Salary2Value = Salary2Value, @Salary3Value = Salary3Value, @Salary4Value = Salary4Value, 
			@Salary5Value = Salary5Value, @Salary6Value = Salary6Value, @Salary7Value = Salary7Value , @PayCycleID = PayCycleID,
			@EmployersID = EmployersID
		from inserted
		
		Select @Salary1Value_Old = Salary1Value, @Salary2Value_Old = Salary2Value, @Salary3Value_Old = Salary3Value, 	@Salary4Value_Old = Salary4Value, 
			@Salary5Value_Old = Salary5Value, @Salary6Value_Old = Salary6Value, @Salary7Value_Old = Salary7Value , @PayCycleID_Old = PayCycleID
			from Deleted
		
	END

StandardProcessing:
	BEGIN
		DELETE From NextYearDefaultAllocationProcessed Where PersonsID = @PersonsID		-- TD #8889

		if (Update(PayCycleID)) -- eeCostFieldID = 18
			begin
				select @OldValue = @PayCycleID_Old, @NewValue = @PayCycleID
				exec Stp_Change @PersonsID, @EmployersID, 18, @OldValue, @NewValue
			end
		if (Update(Salary1Value)) -- eeCostFieldID = 19
			begin
				select @OldValue = @Salary1Value_Old, @NewValue = @Salary1Value
				exec Stp_Change @PersonsID, @EmployersID, 19, @OldValue, @NewValue
			end
		if (Update(Salary2Value)) -- eeCostFieldID = 20
			begin
				select @OldValue = @Salary2Value_Old, @NewValue = @Salary2Value
				exec Stp_Change @PersonsID, @EmployersID, 20, @OldValue, @NewValue
			end
		if (Update(Salary3Value)) -- eeCostFieldID = 21
			begin
				select @OldValue = @Salary3Value_Old, @NewValue = @Salary3Value
				exec Stp_Change @PersonsID, @EmployersID, 21, @OldValue, @NewValue
			end
		if (Update(Salary4Value)) -- eeCostFieldID = 22
			begin
				select @OldValue = @Salary4Value_Old, @NewValue = @Salary4Value
				exec Stp_Change @PersonsID, @EmployersID, 22, @OldValue, @NewValue
			end
		if (Update(Salary5Value)) -- eeCostFieldID = 23
			begin
				select @OldValue = @Salary5Value_Old, @NewValue = @Salary5Value
				exec Stp_Change @PersonsID, @EmployersID, 23, @OldValue, @NewValue
			end
		if (Update(Salary6Value)) -- eeCostFieldID = 24
			begin
				select @OldValue = @Salary6Value_Old, @NewValue = @Salary6Value
				exec Stp_Change @PersonsID, @EmployersID, 24, @OldValue, @NewValue
			end
		if (Update(Salary7Value)) -- eeCostFieldID = 25
			begin
				select @OldValue = @Salary7Value_Old, @NewValue = @Salary7Value
				exec Stp_Change @PersonsID, @EmployersID, 25, @OldValue, @NewValue
			end
		
		-- if more than 1 record then returns back to the cursor to process the next record
		if @RecordCount > 1	
			goto CursorProcessing
	END

EndResult:

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

