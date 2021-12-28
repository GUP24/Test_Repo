IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_PersonsComment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_PersonsComment]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_PersonsComment
	@PersonsID int,
	@Comment varchar(500),
	@eeCommentTypeID int,
	@AuditLogonID int,
	@PersonsCommentID int output
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_I_PersonsComment
	-- Purpose	: For Persons Comments made through the web site
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/24/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int,@Comment varchar(500),@eeCommentTypeID int,@AuditLogonID int,@PersonsCommentID int
--Select @PersonsID=1,@Comment='Test Comment #1',@eeCommentTypeID=1,@AuditLogonID=-2
--End Test Code

BEGIN
	SET NOCOUNT ON

	SET @PersonsCommentID = -1

	INSERT INTO PersonsComment 
		(PersonsID,Comment,eeCommentTypeID,AuditLogonID)
	VALUES
		(@PersonsID,@Comment,@eeCommentTypeID,@AuditLogonID)

	SET @PersonsCommentID = @@IDENTITY
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO