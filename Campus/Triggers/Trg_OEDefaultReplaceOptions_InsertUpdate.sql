if exists (select * from sys.objects where object_id = object_id(N'[dbo].Trg_OEDefaultReplaceOptions_InsertUpdate') and OBJECTPROPERTY(object_id, N'IsTrigger') = 1)
drop trigger [dbo].Trg_OEDefaultReplaceOptions_InsertUpdate
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/**********************************************************************************************************************************************
Trigger Name		: Trg_OEDefaultReplaceOptions_InsertUpdate
	-- Purpose		: 
	-- Created By	: Subhash Darisipudi
	-- Created On	: 8/6/2009

	-- Modifications:
	
Date			Name			Description
**********************************************************************************************************************************************/
CREATE TRIGGER [dbo].[Trg_OEDefaultReplaceOptions_InsertUpdate] ON [dbo].[OEDefaultReplaceOptions] 
FOR INSERT,UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

DELETE	nydap
FROM	INSERTED i
		INNER JOIN NextYearDefaultAllocationProcessed nydap ON i.ProductsID = nydap.ProductsID

END



