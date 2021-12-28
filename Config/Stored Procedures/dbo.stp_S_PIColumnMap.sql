
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE stage.stp_S_PIColumnMap
	@intPIThirdPartyApplicationID int,
	@intNextYearFlag int,
	@CNFServerInfoID int

AS
/********************************************************************************
FOR:		stp_S_PIColumnMap
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return the list of column mapping by 3rd party application ID (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE	@intPIThirdPartyApplicationID int, @CNFServerInfoID int
--SELECT 	@intPIThirdPartyApplicationID = 1,@CNFServerInfoID = 1
-- End Test Data

CREATE TABLE #tblColumnMap(
	PI_Column_Map_ID int,
	EE_Column_ID int,
	TableColumn varchar(101),
	PI_Campus_Value varchar(50),
	CampusValueName varchar(255),
	PI_Third_Party_Value varchar(50),
	PI_Data_Change_Date smalldatetime,
	LastUpdatedBy varchar(101))

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(4000)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, ClassName, PI_Third_Party_Value,
			cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
		FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info a ON cm.PI_Third_Party_Application_ID = a.PI_Third_Party_Application_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i ON a.PI_Third_Party_ID = i.PI_Third_Party_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes cl ON CAST(cm.PI_Campus_Value AS int) = cl.eeClassID AND i.PI_Campus_Employers_ID = cl.EmployersID
			LEFT OUTER JOIN (CNF_Logon l 
				INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
		WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
			' AND cm.EE_Column_ID = 1'

INSERT INTO #tblColumnMap
	EXEC sp_executeSQL @cmd

SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, el.Name, PI_Third_Party_Value,
			cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
		FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info a ON cm.PI_Third_Party_Application_ID = a.PI_Third_Party_Application_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i ON a.PI_Third_Party_ID = i.PI_Third_Party_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersLocation el ON CAST(cm.PI_Campus_Value AS int) = el.EmployersLocationID AND i.PI_Campus_Employers_ID = el.EmployersID
			LEFT OUTER JOIN (CNF_Logon l 
				INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
		WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
			' AND cm.EE_Column_ID = 2'

INSERT INTO #tblColumnMap
	EXEC sp_executeSQL @cmd

SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, g.GenderName, PI_Third_Party_Value,
			cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
		FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeGender g ON CAST(cm.PI_Campus_Value AS int) = g.eeGenderID
			LEFT OUTER JOIN (CNF_Logon l 
				INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
		WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
			' AND cm.EE_Column_ID = 3'

INSERT INTO #tblColumnMap
	EXEC sp_executeSQL @cmd

If (@intNextYearFlag = 0)
	BEGIN
		SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, ProductName, PI_Third_Party_Value,
					cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
				FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info a ON cm.PI_Third_Party_Application_ID = a.PI_Third_Party_Application_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i ON a.PI_Third_Party_ID = i.PI_Third_Party_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Products p ON CAST(cm.PI_Campus_Value AS int) = p.ProductsID
					LEFT OUTER JOIN (CNF_Logon l 
						INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
				WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
					' AND cm.EE_Column_ID = 4'
		
		INSERT INTO #tblColumnMap
			EXEC sp_executeSQL @cmd
		
		SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, OptionName, PI_Third_Party_Value,
					cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
				FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info a ON cm.PI_Third_Party_Application_ID = a.PI_Third_Party_Application_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i ON a.PI_Third_Party_ID = i.PI_Third_Party_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON CAST(cm.PI_Campus_Value AS int) = o.OptionsID
					LEFT OUTER JOIN (CNF_Logon l 
						INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
				WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
					' AND cm.EE_Column_ID = 5'
		
		INSERT INTO #tblColumnMap
			EXEC sp_executeSQL @cmd
	END
Else If (@intNextYearFlag = 1)
	BEGIN
		SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, OptionName, PI_Third_Party_Value,
					cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
				FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info a ON cm.PI_Third_Party_Application_ID = a.PI_Third_Party_Application_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i ON a.PI_Third_Party_ID = i.PI_Third_Party_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON CAST(cm.PI_Campus_Value AS int) = o.OptionsID
					LEFT OUTER JOIN (CNF_Logon l 
						INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
				WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
					' AND cm.EE_Column_ID = 6'
		
		INSERT INTO #tblColumnMap
			EXEC sp_executeSQL @cmd
		
		SET @cmd =    N'SELECT	PI_Column_Map_ID, cm.EE_Column_ID, EE_Table_Name + "-" + EE_Column_Name, PI_Campus_Value, ProductName, PI_Third_Party_Value,
					cm.PI_Data_Change_Date, CNFFirstName + " " + CNFLastName 
				FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map cm
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info a ON cm.PI_Third_Party_Application_ID = a.PI_Third_Party_Application_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i ON a.PI_Third_Party_ID = i.PI_Third_Party_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Column c ON cm.EE_Column_ID = c.EE_Column_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON CAST(cm.PI_Campus_Value AS int) = p.ProductsID
					LEFT OUTER JOIN (CNF_Logon l 
						INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON cm.PI_Audit_Logon_ID = l.CNFLogonID
				WHERE 	cm.PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)+
					' AND cm.EE_Column_ID = 7'
		
		INSERT INTO #tblColumnMap
			EXEC sp_executeSQL @cmd
	END

SELECT * FROM #tblColumnMap ORDER BY EE_Column_ID, PI_Column_Map_ID

DROP TABLE #tblColumnMap

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

