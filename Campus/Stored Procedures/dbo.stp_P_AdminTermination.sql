IF EXISTS (SELECT  * FROM sysobjects WHERE ID = object_id(N'[dbo].[stp_P_AdminTermination]') AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_P_AdminTermination]
GO

SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_AdminTermination
	@intLogonID int
AS

/******************************************************************************************
PROCEDURE NAME:	stp_P_AdminTermination
AUTHOR:		Carlis Knight
DATE CREATED:	5/16/2005
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY		MODIFICATION
----------  	-----------   		----------------------------------------------------
2/19/2003	Tamara Nizhedorodova	Original Creation
*******************************************************************************************/
SET NOCOUNT ON

-- Begin Variable declaration section
DECLARE @vDB_Inc varchar(20)
DECLARE @nvUpdateSQL nvarchar(1000)
-- End Variable declaration section

SELECT @vDB_Inc = IncCampusDatabaseName from eeDatabaseName

SET @nvUpdateSQL = N'UPDATE ' + ltrim(@vDB_Inc) + '.dbo.Logon SET FirstLogon = 2  WHERE ' + ltrim(@vDB_Inc) + '.dbo.Logon.LogonID = ' + ltrim(@intLogonID)
EXEC sp_executesql @nvUpdateSQL

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO