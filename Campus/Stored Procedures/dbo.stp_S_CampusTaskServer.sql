IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_CampusTaskServer]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_CampusTaskServer]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_CampusTaskServer

AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_CampusTaskServer
	-- Purpose	: Get a list of servers for which a thread is to be started for from this server
	-- Notes	: Release 6.6
	-- Created By	: Carlis Knight
	-- Created On	: 5/5/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

BEGIN
	SET NOCOUNT ON

	SELECT 	Environment 
	FROM 	CampusTaskServer 
	WHERE 	Enabled = 1
END


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO