SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_M_ModifyEmployerEmails    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_ModifyEmployerEmails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_ModifyEmployerEmails]
GO


/****** Object:  Stored Procedure dbo.stp_M_ModifyEmployerEmails    Script Date: 05/01/2002 3:10:10 PM ******/

--Creation Date: 	2/28/2002
--Created By:	Yevgeniy Belov
--Description:	modifies (inserts, updates, deletes) records in EmailTo table based on the passed flags

--Modified By:		Yevgeniy Belov
--Modification Date:	6/12/2002
--Description:		changed RETURN value to an OUTPUT param

/************************************************************************************************************/


CREATE PROCEDURE [dbo].[stp_M_ModifyEmployerEmails] (
@ServerID int,
@eeEmailTypeID int,
@EmployersID int,
@EmailTestFlag int,
@AuditLogonID int,
@EmployerKey varchar(50),
@InsertFlag int,
@UpdateFlag int,
@DeleteFlag int,
@return int Output	-------added 6/11/2002
)

AS

SET NOCOUNT ON

DECLARE @CampDBName varchar(50)
DECLARE @cmd varchar(1000)
--DECLARE @return int	-------commented out 6/11/2002


EXEC stp_S_CampusDatabaseName @ServerID, @CampDBName Output
IF (@CampDBName IS NULL)
    begin
        SET @return = 1	--ERROR occured
        RETURN
    end


IF (@InsertFlag>0) 
	BEGIN
	SET @cmd = 'INSERT INTO '+ltrim(@CampDBName)+'.dbo.EmailTo (EmailID, EmployersID, MailReminderDay, EmailTestFlag, AuditLogonID)' +
			' VALUES (' + CAST(@eeEmailTypeID AS varchar) + ',' + CAST(@EmployersID AS varchar) + ', 0,' + CAST(@EmailTestFlag AS varchar) + ',' + CAST(@AuditLogonID AS varchar)+')'
	END
ELSE IF (@UpdateFlag>0) 
	BEGIN
	SET @cmd = 'UPDATE '+ltrim(@CampDBName)+'.dbo.EmailTo' +
			' SET EmailTestFlag = ' +  CAST(@EmailTestFlag AS varchar) + 
			' WHERE (EmailID = ' + CAST(@eeEmailTypeID AS varchar) + ') AND (EmployersID = ' + CAST(@EmployersID AS varchar) + ')' 
	END
ELSE IF (@DeleteFlag>0) 
	BEGIN
	SET @cmd = 'DELETE FROM '+ltrim(@CampDBName)+'.dbo.EmailTo' +
			' WHERE (EmailID = ' + CAST(@eeEmailTypeID AS varchar) + ') AND (EmployersID = ' + CAST(@EmployersID AS varchar) + ')'
	END 


EXEC (@cmd)

IF (@@ERROR <> 0)
	SET @return = 1	--ERROR occured
ELSE
	SET @return = 0	--SUCCESS

--RETURN (@return)	-------commented out 6/11/2002




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

