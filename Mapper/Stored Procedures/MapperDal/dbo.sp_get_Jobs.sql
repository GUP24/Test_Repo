CREATE PROCEDURE [stage].[sp_get_Jobs]  
  
AS  
  
/******************************************************************  
Purpose : This Proc will get a list of jobs  
  
Inputs :  
  
Returns :  
  
Authors : Jeremy Gannaway  11/21/2011  
  
History :  
  
Notes :  
  
*******************************************************************/  
  
SELECT DISTINCT E.mapEmployersID, E.EmployerName, J.mapJobsID, J.JobName, J.Direction, J.mapJobsTypeID, B.mapBusinessAreaID, B.mapBusinessAreaName, B.mapBusinessAreaShortName, I.mapInterfaceTypeID, I.mapInterfaceTypeName  
FROM mapEmployers E  
 INNER JOIN mapJobs J  
  ON E.mapEmployersID = J.mapEmployersID  
 INNER JOIN mapInterfaceTypes I  
  ON J.mapInterfaceTypeID = I.mapInterfaceTypeID  
 INNER JOIN mapBusinessAreas B  
  ON I.mapBusinessAreaID= B.mapBusinessAreaID 
 LEFT JOIN 
	(SELECT   
		p.userid, 
		CAST(s.items AS Int) AS mapBusinessAreaID   
		FROM [mapUser] p  
		OUTER APPLY dbo.SplitWithNulls(p.mapBusinessAreaIDList, ';') s     
		WHERE     
	p.userid=user 
	) U
	ON U.userId=User  
WHERE 
J.ActiveJob = 1   
AND 
(U.mapBusinessAreaID IS NULL OR U.mapBusinessAreaID=B.mapBusinessAreaID ) 
RETURN  
  
GO

EXEC DBA.StageToDbo

GO
