Create Procedure stage.sp_sync_BFVBHostingGroupConfig (@intJobsID  as int)  

As Begin

/******************************************************************
Purpose : This Proc will select records from mapBFVBHostingGroupConfig

Inputs : mapJobsId
JobID

Returns : None

Authors : Sean Macklin 17-Aug-2015

History:

Notes:

Sample:

Declare @varValue varchar(255)

exec sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT @varValue

*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Select *
	From mapBFVBHostingGroupConfig
	Where mapJobId = @intJobsID
	Order By ClientName

	Return

End
Go

Exec dba.StageToDbo	
Go



