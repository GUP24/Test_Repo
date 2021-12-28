IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_CampusTaskLog]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_CampusTaskLog]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_CampusTaskLog
	(@exceptionMessage varchar(255),@exceptionBlock varchar(25),@taskAction varchar(100))

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_I_CampusTaskLog
	-- Purpose	: inserts a record into the CampusTaskLog table
	-- Created By	: Carlis Knight
	-- Created On	: 9/16/2004

-- Modifications	:
Date			Name			Description

**********************************************************************************************************************************************/
SET NOCOUNT ON

Insert Into CampusTaskLog (exceptionMessage,exceptionBlock,taskAction) 
Values(@exceptionMessage,@exceptionBlock,@taskAction)

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
