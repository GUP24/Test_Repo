SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_GetEmployerEmails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_GetEmployerEmails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_GetEmployerEmails]
GO


/****** Object:  Stored Procedure dbo.stp_M_ModifyEmployerEmails    Script Date: 05/01/2002 3:10:10 PM ******/

--Creation Date: 	2/28/2002
--Created By:		Yevgeniy Belov
--Description:		returns a recordset with ALL e-mail types for a particular employer

--Modified By:		
--Modification Date:	
--Description:		
/************************************************************************************************************/

CREATE PROCEDURE stp_S_GetEmployerEmails
@ServerID int,
@EmpID int
AS

SET NOCOUNT ON

DECLARE @CampDBName varchar(50)
DECLARE @cmd varchar(1000)

---FOR TESTING ONLY-----------
/*DECLARE @ServerID int
DECLARE @EmpID int
SET @ServerID = 1
SET @EmpID = 8*/
---FOR TESTING ONLY-----------

EXEC stp_S_CampusDatabaseName @ServerID, @CampDBName Output
--if Employer has a record in the table, then this email type was selected by the Employer 
SET @cmd = 'SELECT eeET.eeEmailTypesID, eeET.EmailTypeDescription,
		selected = CASE WHEN (ET.EmployersID IS NOT NULL) THEN 1 ELSE 0 END,
		ISNULL(ET.EmailTestFlag, 0) AS EmailTestFlag, ISNULL(ET.DataChangeDate,0) AS DataChangeDate,
		ISNULL((SELECT  CNFFirstName +'' ''+ CNFLastName FROM CNF_UserInfo 
			WHERE CNFUserInfoID = (SELECT CNFUserInfoID FROM CNF_Logon WHERE CNFLogonID = ET.AuditlogonID)),"") AS LastLogonName
  		FROM '+ltrim(@CampDBName)+'.dbo.eeEmailTypes AS eeET LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmailTo AS ET ON (eeET.eeEMailTypesID=ET.EmailID AND ET.EmployersID=' + CAST(@EmpID AS varchar)+')
		WHERE eeET.EmailTypeFlag=0 
		ORDER BY eeET.eeEmailTypesID'

EXEC (@cmd)




GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

