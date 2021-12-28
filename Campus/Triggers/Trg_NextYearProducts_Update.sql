if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_NextYearProducts_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_NextYearProducts_Update]
GO
SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON 
GO

/**********************************************************************************************************************************************
Trigger Name		: Trg_NextYearProducts_Update
	-- Purpose		: 
	-- Created By	: Carlis Knight
	-- Created On	: 10/31/2007

	-- Modifications:
	
Date			Name			Description
02/27/2008		BViall			Added Trigger Bypass code (TD #8439)
03/15/2010		Subhash			Rejected Pending Coverage table and changes included QC#10353
**********************************************************************************************************************************************/
CREATE TRIGGER [Trg_NextYearProducts_Update] ON dbo.NextYearProducts 
FOR UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

Declare @CheckRejectedEOIFlag tinyint, @CheckRejectedEOIFlag_Old tinyint, @ProductsID int

select @CheckRejectedEOIFlag = CheckRejectedEOIFlag, @ProductsID = ProductsID from inserted
select @CheckRejectedEOIFlag_Old = CheckRejectedEOIFlag from deleted

DELETE	nydap
FROM	INSERTED i
		INNER JOIN NextYearDefaultAllocationProcessed nydap ON i.ProductsID = nydap.ProductsID

If (@CheckRejectedEOIFlag != @CheckRejectedEOIFlag_Old And @CheckRejectedEOIFlag = 0)
begin
	Delete from RejectedPendingCoverage Where ProductsID = @ProductsID
end

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

