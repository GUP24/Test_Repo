if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_NextYearDefaultProductCoverage_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_NextYearDefaultProductCoverage_Update]
GO
SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON 
GO

/**********************************************************************************************************************************************
Trigger Name		: Trg_NextYearDefaultProductCoverage_Update
	-- Purpose		: 
	-- Created By	: Carlis Knight
	-- Created On	: 11/2/2007

	-- Modifications:
	
Date			Name			Description
02/27/2008  	BViall			Added Trigger Bypass code (TD #8439)
**********************************************************************************************************************************************/
CREATE TRIGGER [Trg_NextYearDefaultProductCoverage_Update] ON dbo.NextYearDefaultProductCoverage 
FOR INSERT,UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

DELETE	nydap
FROM	INSERTED i
		INNER JOIN NextYearDefaultAllocationProcessed nydap ON i.ProductsID = nydap.ProductsID

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

