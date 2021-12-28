if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Products_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Products_Update]
GO
SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON 
GO

/**********************************************************************************************************************************************
Trigger Name		: Trg_Products_Update
	-- Purpose		: 
	-- Created By	: Subhash Darisipudi
	-- Created On	: 03/16/2010

	-- Modifications:
	
Date			Name			Description
03/16/2010		Subhash			Rejected Pending Coverage table and changes included QC#10353
**********************************************************************************************************************************************/
CREATE TRIGGER [Trg_Products_Update] ON dbo.Products 
FOR UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

Declare @CheckRejectedEOIFlag tinyint, @CheckRejectedEOIFlag_Old tinyint, @ProductsID int

select @CheckRejectedEOIFlag = CheckRejectedEOIFlag, @ProductsID = ProductsID from inserted
select @CheckRejectedEOIFlag_Old = CheckRejectedEOIFlag from deleted

If (@CheckRejectedEOIFlag != @CheckRejectedEOIFlag_Old And @CheckRejectedEOIFlag = 0)
	Delete from RejectedPendingCoverage Where ProductsID = @ProductsID


END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

