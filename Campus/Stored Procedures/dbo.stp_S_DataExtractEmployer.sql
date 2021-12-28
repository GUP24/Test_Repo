/******************************************************************************************
PROCEDURE NAME:	stp_S_DataExtractEmployer
AUTHOR:		Carlis Knight
DATE CREATED:	07/29/2008
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_DataExtractEmployer
	@intEmployersID	INT,
	@intAdministrationID INT
AS

SELECT	d.DataExtractsID, d.DataExtractName, 
		CASE WHEN a.DataExtractsID IS NULL THEN 0 ELSE 1 END [HaveAccess]
FROM	DataExtractDescription d
		LEFT OUTER JOIN DataExtractAdmin a 
			ON d.DataExtractsID = a.DataExtractsID 
				AND d.EmployersID = a.EmployersID
				AND a.AdministrationID = @intAdministrationID
WHERE	d.EmployersID = @intEmployersID
ORDER BY DataExtractName

