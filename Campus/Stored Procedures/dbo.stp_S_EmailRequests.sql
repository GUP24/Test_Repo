IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_EmailRequests]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_EmailRequests]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_EmailRequests
	@intEmailRequestID int = 0
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_EmailRequests
	-- Purpose	: Outstanding request for the Email Engine to process
	-- Notes	: Release 6.6
	-- Created By	: Carlis Knight
	-- Created On	: 4/29/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/
BEGIN
	SET NOCOUNT ON

		If @intEmailRequestID = 0
			SELECT 	EmailRequestID, EmployersID, er.PersonsID 
			FROM 	EmailRequests er
				INNER JOIN Persons p ON er.PersonsID = p.PersonsID
			WHERE 	SentFlag = 0
		Else
			SELECT 	EmailRequestID, EmployersID, er.PersonsID 
			FROM 	EmailRequests er
				INNER JOIN Persons p ON er.PersonsID = p.PersonsID
			WHERE 	SentFlag = 0
				AND EmailRequestID = @intEmailRequestID

	END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO