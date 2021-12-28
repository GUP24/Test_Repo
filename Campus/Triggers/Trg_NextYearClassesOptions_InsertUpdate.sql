if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_NextYearClassesOptions_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_NextYearClassesOptions_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON 
GO

/**********************************************************************************************************************************************
Trigger Name		: Trg_NextYearClassesOptions_InsertUpdate
	-- Purpose		: 
	-- Created By	: Carlis Knight
	-- Created On	: 10/31/2007

	-- Modifications:
	
Date			Name			Description
02/27/2008		BViall			Added Trigger Bypass Code
**********************************************************************************************************************************************/
CREATE TRIGGER [Trg_NextYearClassesOptions_InsertUpdate] ON dbo.NextYearClassesOptions 
FOR INSERT,UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

DELETE	nydap
FROM	INSERTED i
		INNER JOIN NextYearDefaultAllocationProcessed nydap on i.ProductsID = nydap.ProductsID

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

