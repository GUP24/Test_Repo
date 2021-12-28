SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_GetEmailTemplate    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_GetEmailTemplate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_GetEmailTemplate]
GO


/****** Object:  Stored Procedure dbo.stp_S_GetEmailTemplate    Script Date: 05/01/2002 3:08:18 PM ******/

--Creation Date: 	2/27/2002
--Created By:	Yevgeniy Belov
--Description:	returns RS with EMAIL BODY and OTHER related info for a certain EmployerID/eeEmailTypeID 
		--combination (see EmailTemplates table)

--Modified By
--Modification Date:
--Description:
/********************************************************************************************************/

CREATE PROCEDURE stp_S_GetEmailTemplate
@ServerID int,
@EmployersID int,
@eeEmailTypeID int

AS

SET NOCOUNT ON
DECLARE @CampDBName varchar(50)
DECLARE @cmdSubQuery varchar(500)
DECLARE @cmd varchar(1000)


---FOR TESTING ONLY-----------
/*DECLARE @ServerID int
DECLARE @EmployersID int
DECLARE @eeEmailTypeID int
SET @ServerID = 1
SET @EmployersID = 8
SET @eeEmailTypeID = 1*/
---FOR TESTING ONLY-----------


EXEC stp_S_CampusDatabaseName @ServerID, @CampDBName Output

--this subquery returns EmailTemplateID for a certain Employer/eeEmailType combination
--it checks if a customized template exists for an Employer based on the EmployerID/eeEmailTypeID combination (if a custom template exist, it returns EmailTemplateID based on passed
--EmployerID and eeEmailTypeID; if it does NOT exist, EmailTemplateID is returned based on passed eeEmailTypeID and EmployerID=0)
SET @cmdSubQuery = 'SELECT subET.EmailTemplateID' +
			' FROM '+ltrim(@CampDBName)+'.dbo.EmailTemplates AS subET' +
			' WHERE (eeEmailTypesID = ' + CAST(@eeEmailTypeID AS varchar) + ') AND (EmployersID = ' +
					' (SELECT CASE' +	
							' WHEN count(*)=0 THEN 0' +			--if NO CUSTOM template, then use 0 (default)
							' ELSE ' + CAST(@EmployersID AS varchar) +	--if CUSTOM template, then use passed value
						  ' END' +
					'  FROM '+ltrim(@CampDBName)+'.dbo.EmailTemplates' +
					'  WHERE (eeEmailTypesID = ' + CAST(@eeEmailTypeID AS varchar) + ') AND (EmployersID =' + CAST(@EmployersID AS varchar) + ')))'


--get template text and OTHER email INFO (@cmdTemplateID contains SUBQUERY defined above)
SET @cmd = 'SELECT ET.Subject, ET.ccRecipients, ET.bccRecipients, ETT.EmailText 
		FROM '+ltrim(@CampDBName)+'.dbo.EmailTemplateText AS ETT
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmailTemplates AS ET
		ON ETT.EmailTemplateID = ET.EmailTemplateID
		WHERE ETT.EmailTemplateID = (' + @cmdSubQuery + ')
		ORDER BY OrderNum'

EXEC (@cmd)





GO
SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

