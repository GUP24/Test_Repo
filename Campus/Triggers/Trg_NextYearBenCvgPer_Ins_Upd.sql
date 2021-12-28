if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NextYearBenCvgPer_Ins_Upd]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NextYearBenCvgPer_Ins_Upd]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO


CREATE TRIGGER [trg_NextYearBenCvgPer_Ins_Upd] ON [dbo].[NextYearBenCvgPer] 
FOR INSERT, UPDATE
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsID int, @DependentsID int, @ProductsID Int, @EmployersID Int, @IsP int

Declare cBen_NY cursor for 
	Select PersonsID, DependentsID, ProductsID, EmployersID , IsPrimary from Inserted
Open cBen_NY
Fetch Next from cBen_NY into @PersonsID, @DependentsID, @ProductsID, @EmployersID , @IsP
while @@Fetch_Status = 0
	Begin
	If @IsP = 2
	Delete from  NextYearBenCvgPer where PersonsID = @PersonsID and DependentsID = @DependentsID 
			and ProductsID = @ProductsID and  EmployersID  = @EmployersID
	Fetch Next from cBen_NY into @PersonsID, @DependentsID, @ProductsID, @EmployersID , @IsP
	End
Close cBen_NY
Deallocate cBen_NY

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

