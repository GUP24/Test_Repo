if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_PersonSalaryValue_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_PersonSalaryValue_Update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER [Trg_PersonSalaryValue_Update] ON dbo.PersonSalaryValue 
FOR UPDATE

AS

/*
Modification History-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Date		Modified By	Remarks
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
08/21/2002	sdarisipudi	Created for CostProcssing Table Update
04/11/2005	yogesh		Upgraded the process to handle bulk updates, Project 66-20/TD 3612
06/03/2005	Subhash		Salary changes recorded for Person Profile Processing Proj #66-08
02/27/2008	BViall		Added Trigger Bypass Code (TD #8439)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsID int,	 @EmployersID int, @Salary1Value decimal(18,4), @Salary2Value decimal(18,4), @Salary3Value decimal(18,4), @Salary4Value decimal(18,4), @Salary5Value decimal(18,4), @Salary6Value	decimal(18,4), @Salary7Value decimal(18,4),
	@Salary1Value_Old decimal(18,4), @Salary2Value_Old decimal(18,4), @Salary3Value_Old decimal(18,4), @Salary4Value_Old decimal(18,4), @Salary5Value_Old decimal(18,4), @Salary6Value_Old	decimal(18,4), @Salary7Value_Old decimal(18,4), 
	@OldValue varchar(25), @NewValue varchar(25) 
Declare @Today smalldatetime, @AuditLogonID int
Declare @tempTblPPPInsert int, @ProcessOrder int

Declare @RecordCount int

Declare @tblSalaryChanges table (PersonsID int, AuditLogonID int, ProcessOrder int identity(1,1))
Declare @j int,@i int

Create table #SalaryValuesPPPInsert(PersonsID int, EmployersID int, SalaryTypeID int, OldValue decimal(18,2), NewValue decimal(18,2), ProcessOrder int)

Set @j = 1

Set @ToDay = convert(varchar(10),getdate(),101)

Begin
	SET NOCOUNT ON
	Select @RecordCount  = count(*) from Inserted

	If @RecordCount > 1
		Begin
			Insert into @tblSalaryChanges (PersonsID, AuditLogonID)
				Select i.PersonsID, i.AuditLogonID from 
					Inserted i
					INNER JOIN Deleted d ON i.PersonsID = d.PersonsID
				Where 	(i.Salary1Value != d.Salary1Value and i.Salary1Value >= 0 and d.Salary1Value >= 0) OR
						(i.Salary2Value != d.Salary2Value and i.Salary2Value >= 0 and d.Salary2Value >= 0) OR
						(i.Salary3Value != d.Salary3Value and i.Salary3Value >= 0 and d.Salary3Value >= 0) OR
						(i.Salary4Value != d.Salary4Value and i.Salary4Value >= 0 and d.Salary4Value >= 0) OR
						(i.Salary5Value != d.Salary5Value and i.Salary5Value >= 0 and d.Salary5Value >= 0) OR	
						(i.Salary6Value != d.Salary6Value and i.Salary6Value >= 0 and d.Salary6Value >= 0) OR
						(i.Salary7Value != d.Salary7Value and i.Salary7Value >= 0 and d.Salary7Value >= 0) 
			if (Select count(*) from @tblSalaryChanges) > 0
				begin
					Select @i = count(*) from @tblSalaryChanges

					While @j <= @i
						Begin

							Select @PersonsID  = PersonsID, @AuditLogonID = AuditLogonID from @tblSalaryChanges where ProcessOrder = @j

							Select @EmployersID = EmployersID, @Salary1Value = Salary1Value, @Salary2Value = Salary2Value, @Salary3Value = Salary3Value, @Salary4Value = Salary4Value, 
								@Salary5Value = Salary5Value, @Salary6Value = Salary6Value, @Salary7Value = Salary7Value 
								from inserted Where PersonsID = @PersonsID

							Select @Salary1Value_Old = Salary1Value, @Salary2Value_Old = Salary2Value, @Salary3Value_Old = Salary3Value, 	@Salary4Value_Old = Salary4Value, 
								@Salary5Value_Old = Salary5Value, @Salary6Value_Old = Salary6Value, @Salary7Value_Old = Salary7Value 
								from Deleted Where PersonsID = @PersonsID

							If Not Exists (Select * from PersonProfileProcessing Where PersonsID = @PersonsID And eeEventsID = 84 And ProcessFlag = 0)
								Begin
									Insert Into PersonProfileProcessing(PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID) 
									Values(@PersonsID, @EmployersID, 84, 0, 0, @Today, 0, @AuditLogonID)
		
									Set @tempTblPPPInsert = 0
								End
							Else
								Begin
									Set @tempTblPPPInsert = 1
									Set @ProcessOrder = 0
								End

							if (@Salary1Value != @Salary1Value_old and @Salary1Value >= 0 and @Salary1Value_old >= 0) -- eeCostFieldID = 11
								begin
									Set @OldValue = @Salary1Value_Old
									Set @NewValue = @Salary1Value
									exec Stp_Change @PersonsID, @EmployersID, 11, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End

								end
							if (@Salary2Value != @Salary2Value_old and @Salary2Value >= 0 and @Salary2Value_old >= 0) -- eeCostFieldID = 12
								begin
									Set @OldValue = @Salary2Value_Old
									Set @NewValue = @Salary2Value
									exec Stp_Change @PersonsID, @EmployersID, 12, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End
								end
							if (@Salary3Value != @Salary3Value_old and @Salary3Value >= 0 and @Salary3Value_old >= 0) -- eeCostFieldID = 13
								begin
									Set @OldValue = @Salary1Value_Old
									Set @NewValue = @Salary1Value
									exec Stp_Change @PersonsID, @EmployersID, 13, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End
								end
							if (@Salary4Value != @Salary4Value_old and @Salary4Value >= 0 and @Salary4Value_old >= 0) -- eeCostFieldID = 14
								begin
									Set @OldValue = @Salary4Value_Old
									Set @NewValue = @Salary4Value
									exec Stp_Change @PersonsID, @EmployersID, 14, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End
								end
							if (@Salary5Value != @Salary5Value_old and @Salary5Value >= 0 and @Salary5Value_old >= 0) -- eeCostFieldID = 15
								begin
									Set @OldValue = @Salary5Value_Old
									Set @NewValue = @Salary5Value
									exec Stp_Change @PersonsID, @EmployersID, 15, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End
								end
							if (@Salary6Value != @Salary6Value_old and @Salary6Value >= 0 and @Salary6Value_old >= 0) -- eeCostFieldID = 16
								begin
									Set @OldValue = @Salary6Value_Old
									Set @NewValue = @Salary6Value
									exec Stp_Change @PersonsID, @EmployersID, 16, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End
								end
							if (@Salary7Value != @Salary7Value_old and @Salary7Value >= 0 and @Salary7Value_old >= 0) -- eeCostFieldID = 17
								begin
									Set @OldValue = @Salary7Value_Old
									Set @NewValue = @Salary7Value
									exec Stp_Change @PersonsID, @EmployersID, 17, @OldValue, @NewValue

									If @tempTblPPPInsert = 1
										Begin
											Set @ProcessOrder = @ProcessOrder + 1
											Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
											Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
										End
								end

							If @tempTblPPPInsert = 1
								begin
									Exec Stp_P_PersonProfileInsert @PersonsID, @EmployersID, 84, 0, 0, @Today, @AuditLogonID
									Delete from #SalaryValuesPPPInsert
									Set @tempTblPPPInsert = 0
								end

							Set @j = @j + 1
						End
				end
		End
	Else
		Begin
			Select @PersonsID = PersonsID,	@EmployersID = EmployersID, @Salary1Value = Salary1Value, @Salary2Value = Salary2Value, @Salary3Value = Salary3Value, @Salary4Value = Salary4Value, 
				@Salary5Value = Salary5Value, @Salary6Value = Salary6Value, @Salary7Value = Salary7Value, @AuditLogonID = AuditLogonID  
				from inserted

			Select @Salary1Value_Old = Salary1Value, @Salary2Value_Old = Salary2Value, @Salary3Value_Old = Salary3Value, 	@Salary4Value_Old = Salary4Value, 
				@Salary5Value_Old = Salary5Value, @Salary6Value_Old = Salary6Value, @Salary7Value_Old = Salary7Value 
				from Deleted

			If	(@Salary1Value_Old != @Salary1Value and @Salary1Value_Old >= 0 and @Salary1Value >= 0) OR
				(@Salary2Value_Old != @Salary2Value and @Salary2Value_Old >= 0 and @Salary2Value >= 0) OR
				(@Salary3Value_Old != @Salary3Value and @Salary3Value_Old >= 0 and @Salary3Value >= 0) OR
				(@Salary4Value_Old != @Salary4Value and @Salary4Value_Old >= 0 and @Salary4Value >= 0) OR
				(@Salary5Value_Old != @Salary5Value and @Salary5Value_Old >= 0 and @Salary5Value >= 0) OR
				(@Salary6Value_Old != @Salary6Value and @Salary6Value_Old >= 0 and @Salary6Value >= 0) OR
				(@Salary7Value_Old != @Salary7Value and @Salary7Value_Old >= 0 and @Salary7Value >= 0)  
				Begin

					If Not Exists (Select * from PersonProfileProcessing Where PersonsID = @PersonsID And eeEventsID = 84 And ProcessFlag = 0)
						Begin
							Insert Into PersonProfileProcessing(PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID) 
							Values(@PersonsID, @EmployersID, 84, 0, 0, @Today, 0, @AuditLogonID)

							Set @tempTblPPPInsert = 0
						End
					Else
						Begin
							Set @tempTblPPPInsert = 1
							Set @ProcessOrder = 0
						End
		
					if (Update(Salary1Value)) -- eeCostFieldID = 11
						begin
							select @OldValue = @Salary1Value_Old, @NewValue = @Salary1Value
							exec Stp_Change @PersonsID, @EmployersID, 11, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary1Value_Old <> @Salary1Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 11, @OldValue, @NewValue, @ProcessOrder)
								End
						end
					if (Update(Salary2Value)) -- eeCostFieldID = 12
						begin
							select @OldValue = @Salary2Value_Old, @NewValue = @Salary2Value
							exec Stp_Change @PersonsID, @EmployersID, 12, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary2Value_Old <> @Salary2Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 12, @OldValue, @NewValue, @ProcessOrder)
								End
						end
					if (Update(Salary3Value)) -- eeCostFieldID = 13
						begin
							select @OldValue = @Salary3Value_Old, @NewValue = @Salary3Value
							exec Stp_Change @PersonsID, @EmployersID, 13, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary3Value_Old <> @Salary3Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 13, @OldValue, @NewValue, @ProcessOrder)
								End

						end
					if (Update(Salary4Value)) -- eeCostFieldID = 14
						begin
							select @OldValue = @Salary4Value_Old, @NewValue = @Salary4Value
							exec Stp_Change @PersonsID, @EmployersID, 14, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary4Value_Old <> @Salary4Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 14, @OldValue, @NewValue, @ProcessOrder)
								End
						end
					if (Update(Salary5Value)) -- eeCostFieldID = 15
						begin
							select @OldValue = @Salary5Value_Old, @NewValue = @Salary5Value
							exec Stp_Change @PersonsID, @EmployersID, 15, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary5Value_Old <> @Salary5Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 15, @OldValue, @NewValue, @ProcessOrder)
								End
						end
					if (Update(Salary6Value)) -- eeCostFieldID = 16
						begin
							select @OldValue = @Salary6Value_Old, @NewValue = @Salary6Value
							exec Stp_Change @PersonsID, @EmployersID, 16, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary6Value_Old <> @Salary6Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 16, @OldValue, @NewValue, @ProcessOrder)
								End
						end
					if (Update(Salary7Value)) -- eeCostFieldID = 17
						begin
							select @OldValue = @Salary7Value_Old, @NewValue = @Salary7Value
							exec Stp_Change @PersonsID, @EmployersID, 17, @OldValue, @NewValue

							If @tempTblPPPInsert = 1 AND (@Salary7Value_Old <> @Salary7Value)
								Begin
									Set @ProcessOrder = @ProcessOrder + 1
									Insert Into #SalaryValuesPPPInsert(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue, ProcessOrder)
									Values (@PersonsID, @EmployersID, 17, @OldValue, @NewValue, @ProcessOrder)
								End
						end
					
					If @tempTblPPPInsert = 1
						begin
							Exec Stp_P_PersonProfileInsert @PersonsID, @EmployersID, 84, 0, 0, @Today, @AuditLogonID
							Delete from #SalaryValuesPPPInsert
							Set @tempTblPPPInsert = 0
						end
				End
		end
End

Drop Table #SalaryValuesPPPInsert

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

