if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_NextYearSalaries_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_NextYearSalaries_Insert]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER [Trg_NextYearSalaries_Insert] ON [dbo].[NextYearSalaries] 
FOR UPDATE

AS

/*
Modification History-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Date		Modified By	Remarks
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
08/01/2008	BViall		Created to DELETE FROM NextYearDefaultAllocationProcessed table when a NYSalary record is inserted (TD #8889)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

	Declare @PersonsID int, @RecordCount int

	Select @RecordCount  = count(*) from Inserted

	If (@RecordCount > 1)
		BEGIN
			Declare curNYSV Cursor Fast_Forward For
				Select 	PersonsID
				From	inserted

			Open curNYSV

			Fetch Next From curNYSV Into @PersonsID

			While @@Fetch_Status = 0
				BEGIN					
					DELETE From NextYearDefaultAllocationProcessed Where PersonsID = @PersonsID		-- TD #8889

					Fetch Next From curNYSV Into @PersonsID
				END
			
			Close curNYSV
			Deallocate curNYSV
		END
	Else
		BEGIN			
			Select	@PersonsID = PersonsID
			From	inserted

			DELETE From NextYearDefaultAllocationProcessed Where PersonsID = @PersonsID		-- TD #8889
			
		END

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

