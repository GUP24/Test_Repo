IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_CampusErrorLog]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_CampusErrorLog]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_CampusErrorLog
	@TaskID int,
	@EmployersID int,
	@ProductsID int,
	@PersonsID int,
	@ErrorMessage varchar(500),
	@AuditLogonID int
AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_I_CampusErrorLog
	-- Purpose	: This is used to log error from our backend processes
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 2/11/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @TaskID int,@EmployersID int,@ProductsID int,@PersonsID int,@ErrorMessage varchar(500),@AuditLogonID int
--Select @TaskID=28,@EmployersID=1,@ProductsID=3,@PersonsID=1,@ErrorMessage='This is a test message',@AuditLogonID=-2
--End Test Code

BEGIN
	SET NOCOUNT ON

	INSERT INTO CampusErrorLog 
		(TaskID,EmployersID,ProductsID,PersonsID,ErrorMessage,AuditLogonID)
	VALUES
		(@TaskID,@EmployersID,@ProductsID,@PersonsID,@ErrorMessage,@AuditLogonID)

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO