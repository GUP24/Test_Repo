if exists (select * from sys.objects where object_id = object_id(N'[dbo].Trg_OEDefaults_InsertUpdate') and OBJECTPROPERTY(object_id, N'IsTrigger') = 1)
drop trigger [dbo].Trg_OEDefaults_InsertUpdate
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/**********************************************************************************************************************************************
Trigger Name		: Trg_OEDefaults_InsertUpdate
	-- Purpose		: 
	-- Created By	: Carlis Knight
	-- Created On	: 11/12/2008

	-- Modifications:
	
Date			Name			Description
**********************************************************************************************************************************************/
CREATE TRIGGER [dbo].[Trg_OEDefaults_InsertUpdate] ON [dbo].[OEDefaults] 
FOR INSERT,UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

DELETE	nydap
FROM	INSERTED i
		INNER JOIN NextYearDefaultAllocationProcessed nydap ON i.ProductsID = nydap.ProductsID

END



