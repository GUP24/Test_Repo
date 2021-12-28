

/******************************************************************************************
PROCEDURE NAME:	stp_PlugIn_FindPluginURL
AUTHOR:		Tamara Nizhedorodova
DATE CREATED:	4/8/2003
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
8/21/2003	yogesh		changed the stored procedure to point to NextYearOptions table
*******************************************************************************************/
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PlugIn_FindOptionIDByProdOptOutFlag]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PlugIn_FindOptionIDByProdOptOutFlag]
GO
CREATE PROCEDURE [dbo].[stp_PlugIn_FindOptionIDByProdOptOutFlag]
(
	@iEmployersID  	int,
	@iProductsID  	int,
	@iOptOutFlag	tinyint
)

WITH ENCRYPTION
AS

--SELECT 	OptionsID FROM Options 
--WHERE   EmployersID = @iEmployersID and ProductsID = @iProductsID and OptOutFlag = @iOptOutFlag

SELECT OptionsID FROM NextYearOptions 
WHERE   EmployersID = @iEmployersID and ProductsID = @iProductsID and OptOutFlag = @iOptOutFlag
 
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PlugIn_FindOptionIDByProdOptOutFlag]  TO [eeCampus]
GO